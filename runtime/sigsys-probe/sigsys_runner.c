/*
 * dsh-go direct-launch SIGSYS runner.
 *
 * Android 9's app seccomp filter traps syscalls that glibc 2.39 calls while
 * initialising the dynamic loader (set_robust_list, rseq) and later from
 * pthreads (clone3).  The kernel runs seccomp before the traced process can
 * install a signal handler, so an LD_PRELOAD probe is too late.
 *
 * This small bionic executable sits between the app and ld-linux.  It traces
 * the child (and its cloned threads/processes), logs each seccomp SIGSYS with
 * its syscall number, and suppresses the signal.  The trapped syscall then
 * returns -ENOSYS, which is the fallback glibc expects for optional syscalls.
 * It is not a general syscall translator: only SIGSYS delivery stops.
 */
#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ptrace.h>
#include <sys/types.h>
#include <sys/uio.h>
#include <sys/wait.h>
#include <unistd.h>

#ifndef __WALL
#define __WALL 0x40000000
#endif
#ifndef PTRACE_GETREGSET
#define PTRACE_GETREGSET 0x4204
#endif
#ifndef PTRACE_SETREGSET
#define PTRACE_SETREGSET 0x4205
#endif
#ifndef NT_PRSTATUS
#define NT_PRSTATUS 1
#endif
#ifndef PTRACE_O_TRACEEXEC
#define PTRACE_O_TRACEEXEC 0x00000010
#endif
#ifndef PTRACE_EVENT_EXEC
#define PTRACE_EVENT_EXEC 4
#endif

#define SYS_SECCOMP 1

static volatile sig_atomic_t traced_child = 0;

static void forward_signal(int sig) {
    pid_t child = (pid_t)traced_child;
    if (child > 0) kill(child, sig);
}

static void write_log(const char *text) {
    if (text == 0) return;
    ssize_t ignored = write(2, text, strlen(text));
    (void)ignored;
}

static int setup_failed(const char *reason) {
    write_log("[dsh-app-direct] launch failed: runner ");
    write_log(reason);
    write_log("\n");
    return 127;
}

static void log_caught(int syscall_nr, int code) {
    char buf[160];
    int n = snprintf(buf, sizeof(buf),
        "[dsh-sigsys-probe] caught syscall=%d code=%d (suppressed)\n", syscall_nr, code);
    if (n > 0) {
        ssize_t ignored = write(2, buf, (size_t)(n < (int)sizeof(buf) ? n : (int)sizeof(buf) - 1));
        (void)ignored;
    }
}

static long trace_options(void) {
    long options = PTRACE_O_TRACECLONE | PTRACE_O_TRACEFORK | PTRACE_O_TRACEVFORK |
        PTRACE_O_TRACEEXEC;
#ifdef PTRACE_O_EXITKILL
    options |= PTRACE_O_EXITKILL;
#endif
    return options;
}

static void set_trace_options(pid_t pid) {
    (void)ptrace(PTRACE_SETOPTIONS, pid, 0, (void *)(uintptr_t)trace_options());
}

static void continue_tracee(pid_t pid, int sig) {
    (void)ptrace(PTRACE_CONT, pid, 0, (void *)(uintptr_t)(unsigned int)sig);
}

/* PRoot is itself a ptrace tracer; a traced PRoot cannot call PTRACE_TRACEME. */
static int is_proot_exec(pid_t pid) {
    char link[64];
    char path[512];
    int n = snprintf(link, sizeof(link), "/proc/%d/exe", (int)pid);
    if (n <= 0 || n >= (int)sizeof(link)) return 0;
    ssize_t len = readlink(link, path, sizeof(path) - 1);
    if (len <= 0) return 0;
    path[len] = '\0';
    const char *base = strrchr(path, '/');
    base = base == 0 ? path : base + 1;
    return strcmp(base, "libproot.so") == 0;
}

static void detach_ptrace_client(pid_t pid) {
    write_log("[dsh-sigsys-probe] detaching ptrace client\n");
    (void)ptrace(PTRACE_DETACH, pid, 0, 0);
}

/*
 * A suppressed seccomp SIGSYS leaves the syscall return register with its
 * argument value.  glibc reads that as a result (clone3 would even look like
 * a successful fork), so write the ENOSYS fallback it expects.
 */
static void set_enosys_return(pid_t pid) {
    unsigned long long regs[64];
    struct iovec iov;
    memset(regs, 0, sizeof(regs));
    iov.iov_base = regs;
    iov.iov_len = sizeof(regs);
    if (ptrace(PTRACE_GETREGSET, pid, (void *)(uintptr_t)NT_PRSTATUS, &iov) != 0) return;
#if defined(__aarch64__)
    const size_t return_index = 0; /* x0 */
#elif defined(__x86_64__)
    const size_t return_index = 10; /* rax */
#else
#error "unsupported architecture"
#endif
    if (return_index >= iov.iov_len / sizeof(regs[0])) return;
    regs[return_index] = (unsigned long long)(long)-ENOSYS;
    (void)ptrace(PTRACE_SETREGSET, pid, (void *)(uintptr_t)NT_PRSTATUS, &iov);
}

static int install_signal_forwarding(void) {
    struct sigaction action;
    memset(&action, 0, sizeof(action));
    action.sa_handler = forward_signal;
    sigemptyset(&action.sa_mask);
    action.sa_flags = SA_RESTART;
    const int signals[] = { SIGTERM, SIGINT, SIGHUP, SIGQUIT };
    for (size_t i = 0; i < sizeof(signals) / sizeof(signals[0]); i++) {
        if (sigaction(signals[i], &action, 0) != 0) return -1;
    }
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        return setup_failed("missing command");
    }
    if (install_signal_forwarding() != 0) {
        return setup_failed("cannot install signal handlers");
    }

    pid_t child = fork();
    if (child < 0) {
        return setup_failed("fork failed");
    }
    if (child == 0) {
        if (ptrace(PTRACE_TRACEME, 0, 0, 0) != 0) {
            write_log("[dsh-app-direct] launch failed: runner ptrace setup failed\n");
            _exit(127);
        }
        execv(argv[1], &argv[1]);
        write_log("[dsh-app-direct] launch failed: runner cannot execute direct loader\n");
        _exit(127);
    }

    traced_child = (sig_atomic_t)child;
    int status = 0;
    pid_t first;
    do { first = waitpid(child, &status, 0); } while (first < 0 && errno == EINTR);
    if (first != child) return setup_failed("initial wait failed");
    if (WIFEXITED(status)) return WEXITSTATUS(status);
    if (WIFSIGNALED(status)) return 128 + WTERMSIG(status);
    if (!WIFSTOPPED(status)) return 127;

    int first_signal = WSTOPSIG(status);
    set_trace_options(child);
    write_log("[dsh-sigsys-probe] runner armed\n");
    continue_tracee(child, first_signal == SIGTRAP ? 0 : first_signal);

    int main_status = 127;
    for (;;) {
        pid_t pid = waitpid(-1, &status, __WALL);
        if (pid < 0) {
            if (errno == EINTR) continue;
            if (errno == ECHILD) break;
            break;
        }
        if (WIFEXITED(status)) {
            if (pid == child) { main_status = WEXITSTATUS(status); break; }
            continue;
        }
        if (WIFSIGNALED(status)) {
            if (pid == child) {
                main_status = 128 + WTERMSIG(status);
                break;
            }
            continue;
        }
        if (!WIFSTOPPED(status)) continue;

        int sig = WSTOPSIG(status);
        unsigned int event = (unsigned int)status >> 16;
        if (sig == SIGTRAP && event != 0) {
            if (event == PTRACE_EVENT_EXEC && is_proot_exec(pid)) {
                detach_ptrace_client(pid);
                continue;
            }
            /* clone/fork/vfork/exec notification: keep running. */
            continue_tracee(pid, 0);
            continue;
        }
        if (sig == SIGSTOP) {
            /* Newly traced thread/process initial stop. */
            set_trace_options(pid);
            continue_tracee(pid, 0);
            continue;
        }
        if (sig == SIGSYS) {
            unsigned char info[128];
            memset(info, 0, sizeof(info));
            long got = ptrace(PTRACE_GETSIGINFO, pid, 0, (void *)info);
            int code = 0;
            int syscall_nr = 0;
            if (got == 0) {
                memcpy(&code, info + 8, sizeof(code));
                memcpy(&syscall_nr, info + 24, sizeof(syscall_nr));
            }
            if (got == 0 && code == SYS_SECCOMP) {
                log_caught(syscall_nr, code);
                /* Suppress the signal and make the trapped syscall return -ENOSYS. */
                set_enosys_return(pid);
                continue_tracee(pid, 0);
            } else {
                /* A real SIGSYS, not seccomp: deliver it unchanged. */
                continue_tracee(pid, sig);
            }
            continue;
        }
        continue_tracee(pid, sig);
    }
    return main_status;
}
