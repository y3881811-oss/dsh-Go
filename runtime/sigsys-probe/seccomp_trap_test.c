/*
 * Test program for the direct-launch SIGSYS runner.
 *
 * Installs a seccomp filter that TRAPs set_robust_list, rseq and clone3, then
 * calls each.  Without a tracer the first trap kills the process with SIGSYS;
 * under sigsys_runner the signal is suppressed and each syscall returns
 * ENOSYS, the fallback glibc expects on Android 9.
 *
 * Build for the host (gcc) or Android (NDK clang) to test the same code.
 */
#include <errno.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <linux/filter.h>
#include <linux/seccomp.h>

#if defined(__aarch64__)
#define TEST_AUDIT_ARCH 0xC00000B7U /* AUDIT_ARCH_AARCH64 */
#define TEST_NR_SET_ROBUST_LIST 99
#define TEST_NR_RSEQ 293
#define TEST_NR_CLONE3 435
#elif defined(__x86_64__)
#define TEST_AUDIT_ARCH 0xC000003EU /* AUDIT_ARCH_X86_64 */
#define TEST_NR_SET_ROBUST_LIST 273
#define TEST_NR_RSEQ 334
#define TEST_NR_CLONE3 435
#else
#error "unsupported architecture"
#endif

#ifndef SECCOMP_RET_ALLOW
#define SECCOMP_RET_ALLOW 0x7fff0000U
#endif
#ifndef SECCOMP_RET_TRAP
#define SECCOMP_RET_TRAP 0x00030000U
#endif
#ifndef SECCOMP_MODE_FILTER
#define SECCOMP_MODE_FILTER 2
#endif
#ifndef PR_SET_NO_NEW_PRIVS
#define PR_SET_NO_NEW_PRIVS 38
#endif
#ifndef PR_SET_SECCOMP
#define PR_SET_SECCOMP 22
#endif

static int install_filter(void) {
    struct sock_filter filter[] = {
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, (uint32_t)offsetof(struct seccomp_data, arch)),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, TEST_AUDIT_ARCH, 1, 0),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_TRAP),
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, (uint32_t)offsetof(struct seccomp_data, nr)),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, TEST_NR_SET_ROBUST_LIST, 2, 0),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, TEST_NR_RSEQ, 1, 0),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, TEST_NR_CLONE3, 0, 1),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_TRAP),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
    };
    struct sock_fprog program = {
        .len = (unsigned short)(sizeof(filter) / sizeof(filter[0])),
        .filter = filter,
    };
    if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0) {
        fprintf(stderr, "trap_test: PR_SET_NO_NEW_PRIVS failed errno=%d\n", errno);
        return -1;
    }
    if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &program) != 0) {
        fprintf(stderr, "trap_test: PR_SET_SECCOMP failed errno=%d\n", errno);
        return -1;
    }
    return 0;
}

static void try_syscall(const char *name, long nr, long a0, long a1, long a2, long a3) {
    errno = 0;
    long rc = syscall(nr, a0, a1, a2, a3);
    fprintf(stderr, "%s: rc=%ld errno=%d\n", name, rc, errno);
}

int main(void) {
    if (install_filter() != 0) return 2;
    fprintf(stderr,
        "trap_test: installed seccomp filter (set_robust_list=%d rseq=%d clone3=%d)\n",
        TEST_NR_SET_ROBUST_LIST, TEST_NR_RSEQ, TEST_NR_CLONE3);
    unsigned long head[2] = {0, 0};
    unsigned long rseq[4] = {0, 0, 0, 0};
    try_syscall("set_robust_list", TEST_NR_SET_ROBUST_LIST, (long)head, (long)sizeof(head), 0, 0);
    try_syscall("rseq", TEST_NR_RSEQ, (long)rseq, 32, 0, 0x53053053L);
    try_syscall("clone3", TEST_NR_CLONE3, 0, 0, 0, 0);
    fprintf(stderr, "trap_test: done\n");
    return 0;
}
