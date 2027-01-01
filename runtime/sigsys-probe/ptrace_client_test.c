/*
 * Test helper for the SIGSYS runner's PRoot detach path.
 *
 * The runner (and the real direct launch path) must detach a tracee before it
 * runs libproot.so, because PRoot itself calls ptrace(PTRACE_TRACEME) in its
 * child.  Built under the name libproot.so, this program forks a child that
 * calls PTRACE_TRACEME; the child only succeeds if the runner detached first.
 */
#include <sys/ptrace.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

int main(void) {
    pid_t child = fork();
    if (child < 0) return 2;
    if (child == 0) {
        if (ptrace(PTRACE_TRACEME, 0, 0, 0) != 0) _exit(1);
        _exit(0);
    }
    int status = 0;
    if (waitpid(child, &status, 0) != child) return 3;
    return WIFEXITED(status) && WEXITSTATUS(status) == 0 ? 0 : 1;
}
