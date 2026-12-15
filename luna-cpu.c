// Read cumulative CPU seconds without attaching a debugger to Luna.
#include <inttypes.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(int argc, char **argv) {
    int pid = argc == 2 ? atoi(argv[1]) : 0;
    struct proc_taskinfo task;
    mach_timebase_info_data_t scale;
    uint64_t threads[512];
    if (pid <= 0 || mach_timebase_info(&scale) != KERN_SUCCESS ||
        proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &task, sizeof task) != sizeof task)
        return 1;

    int bytes = proc_pidinfo(pid, PROC_PIDLISTTHREADS, 0, threads, sizeof threads);
    if (bytes <= 0 || bytes >= (int)sizeof threads) return 1;

    for (size_t i = 0; i < bytes / sizeof *threads; i++) {
        struct proc_threadinfo thread;
        if (proc_pidinfo(pid, PROC_PIDTHREADINFO, threads[i], &thread, sizeof thread)
                != sizeof thread || strcmp(thread.pth_name, "listener: usb listener") != 0)
            continue;

        // Task time is in Mach ticks. Thread time is in nanoseconds.
        double total = (task.pti_total_user + task.pti_total_system) *
                       (double)scale.numer / scale.denom / 1e9;
        double usb = (thread.pth_user_time + thread.pth_system_time) / 1e9;
        printf("%" PRIu64 " %.6f %.6f\n", threads[i], total, usb);
        return 0;
    }
    return 1; // Unrecognized listener or no longer running. Never guess.
}
