// Sample a same-user process without waking it. Build with: clang -O2 Tools/measure.c -o /tmp/mosslet-measure
#include <libproc.h>
#include <mach/mach_time.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
int main(int argc, char **argv) {
    if (argc != 2) return 2;
    int pid = atoi(argv[1]);
    mach_timebase_info_data_t base;
    mach_timebase_info(&base);
    double ns_per_tick = (double)base.numer / base.denom;
    puts("elapsed_s,cpu_s,footprint_mib,energy_j,interrupt_wakeups,package_wakeups");
    double start = (double)mach_continuous_time() * ns_per_tick / 1e9;
    for (int i = 0; i <= 20; i++) {
        struct rusage_info_v6 info = {0};
        if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&info) != 0) { perror("proc_pid_rusage"); return 1; }
        double elapsed = (double)mach_continuous_time() * ns_per_tick / 1e9 - start;
        printf("%.3f,%.9f,%.4f,%.9f,%llu,%llu\n", elapsed,
               (info.ri_user_time + info.ri_system_time) * ns_per_tick / 1e9,
               info.ri_phys_footprint / 1048576.0, info.ri_energy_nj / 1e9,
               info.ri_interrupt_wkups, info.ri_pkg_idle_wkups);
        fflush(stdout);
        if (i < 20) sleep(30);
    }
}
