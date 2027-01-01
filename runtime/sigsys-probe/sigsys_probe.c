/*
 * dsh-go direct-launch SIGSYS probe.
 *
 * Android installs a seccomp filter on app processes.  Direct launch runs the
 * Ubuntu glibc loader without PRoot, so a syscall that the filter traps kills
 * the Node process with SIGSYS before DSH can report anything.  This tiny
 * freestanding shared object is preloaded into direct Node only; its
 * constructor installs a SIGSYS handler that writes the trapped syscall
 * number (and seccomp si_code) to stderr and exits with 159, preserving the
 * normal direct-failure classification while making the cause visible in the
 * app diagnostics / engine log.
 *
 * It deliberately has no libc dependency: the NDK-built library is loaded by
 * the rootfs glibc loader, and all syscalls are issued directly.
 */
typedef unsigned long usize;
typedef unsigned int u32;

#if defined(__aarch64__)
#define PROBE_ARCH "aarch64"
#define SYS_write 64
#define SYS_rt_sigaction 134
#define SYS_rt_sigprocmask 135
#define SYS_rt_sigreturn 139
#define SYS_exit_group 94
static long raw_syscall6(long n, long a0, long a1, long a2, long a3, long a4, long a5) {
    register long x0 asm("x0") = a0;
    register long x1 asm("x1") = a1;
    register long x2 asm("x2") = a2;
    register long x3 asm("x3") = a3;
    register long x4 asm("x4") = a4;
    register long x5 asm("x5") = a5;
    register long x8 asm("x8") = n;
    asm volatile("svc #0" : "+r"(x0) : "r"(x1), "r"(x2), "r"(x3), "r"(x4), "r"(x5), "r"(x8) : "memory");
    return x0;
}
#elif defined(__x86_64__)
#define PROBE_ARCH "x86_64"
#define SYS_write 1
#define SYS_rt_sigaction 13
#define SYS_rt_sigprocmask 14
#define SYS_rt_sigreturn 15
#define SYS_exit_group 231
static long raw_syscall6(long n, long a0, long a1, long a2, long a3, long a4, long a5) {
    register long rax asm("rax") = n;
    register long rdi asm("rdi") = a0;
    register long rsi asm("rsi") = a1;
    register long rdx asm("rdx") = a2;
    register long r10 asm("r10") = a3;
    register long r8 asm("r8") = a4;
    register long r9 asm("r9") = a5;
    asm volatile("syscall"
        : "+a"(rax)
        : "D"(rdi), "S"(rsi), "d"(rdx), "r"(r10), "r"(r8), "r"(r9)
        : "rcx", "r11", "memory");
    return rax;
}
#else
#error "unsupported architecture for the dsh-go SIGSYS probe"
#endif

#define SIGSYS 31
#define SA_SIGINFO 4
#define SA_RESTORER 0x04000000u

/* Linux kernel sigaction ABI (same field order on arm64 and x86_64). */
struct probe_sigaction {
    void (*handler)(int, void *, void *);
    unsigned long flags;
    void (*restorer)(void);
    unsigned long mask;
};

/* Offsets of the SIGSYS siginfo fields (si_signo/errno/code, pad, call_addr). */
struct probe_sigsys_info {
    int signo;
    int error;
    int code;
    int pad;
    void *call_addr;
    int syscall_nr;
    u32 arch;
};

static void probe_write(int fd, const char *text, usize length) {
    if (length == 0) return;
    raw_syscall6(SYS_write, fd, (long)text, (long)length, 0, 0, 0);
}

static void probe_write_uint(int fd, unsigned long value) {
    char digits[24];
    char out[24];
    usize count = 0;
    if (value == 0) {
        probe_write(fd, "0", 1);
        return;
    }
    while (value != 0 && count < sizeof(digits)) {
        digits[count++] = (char)('0' + (value % 10));
        value /= 10;
    }
    for (usize i = 0; i < count; i++) out[i] = digits[count - 1 - i];
    probe_write(fd, out, count);
}

static void probe_restorer(void) {
    raw_syscall6(SYS_rt_sigreturn, 0, 0, 0, 0, 0, 0);
}

static void probe_handler(int signal, void *info, void *context) {
    (void)signal;
    (void)context;
    const struct probe_sigsys_info *si = (const struct probe_sigsys_info *)info;
    static const char prefix[] = "[dsh-sigsys-probe] caught syscall=";
    static const char middle[] = " code=";
    static const char suffix[] = " arch=" PROBE_ARCH "\n";
    probe_write(2, prefix, sizeof(prefix) - 1);
    probe_write_uint(2, si == 0 || si->syscall_nr < 0 ? 0xffffffffUL : (unsigned long)si->syscall_nr);
    probe_write(2, middle, sizeof(middle) - 1);
    probe_write_uint(2, si == 0 ? 0 : (unsigned long)(unsigned int)si->code);
    probe_write(2, suffix, sizeof(suffix) - 1);
    raw_syscall6(SYS_exit_group, 159, 0, 0, 0, 0, 0);
    for (;;) {}
}

static struct probe_sigaction probe_action = {
    probe_handler,
    SA_SIGINFO | SA_RESTORER,
    probe_restorer,
    0,
};

__attribute__((constructor)) static void probe_init(void) {
    long rc = raw_syscall6(SYS_rt_sigaction, SIGSYS, (long)&probe_action, 0, 8, 0, 0);
    /* Direct Node/libuv may block signals; make sure a seccomp trap can reach us. */
    static unsigned long unblock = 1UL << (SIGSYS - 1);
    raw_syscall6(SYS_rt_sigprocmask, 1 /* SIG_UNBLOCK */, (long)&unblock, 0, 8, 0, 0);
    static const char armed[] = "[dsh-sigsys-probe] armed\n";
    probe_write(2, armed, sizeof(armed) - 1);
    if (rc != 0) {
        static const char failed[] = "[dsh-sigsys-probe] sigaction_error=";
        probe_write(2, failed, sizeof(failed) - 1);
        probe_write_uint(2, rc < 0 ? (unsigned long)(-rc) : (unsigned long)rc);
        probe_write(2, "\n", 1);
    }
}
