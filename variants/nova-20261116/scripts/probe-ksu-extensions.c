/* Read-only diagnostic for the pinned SukiSU extension UAPI. No module loading.
 * Build on ARM64 Linux:
 * cc -static -O2 -I/path/to/SukiSU-Ultra/kernel/include \
 *    scripts/probe-ksu-extensions.c -o probe-ksu-extensions
 */
#include <errno.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdbool.h>
#include <stdio.h>
#include <sys/ioctl.h>
#include <sys/syscall.h>
#include <unistd.h>
#include "uapi/supercall.h"
#include "uapi/extension.h"

static int query_kpm(int fd, unsigned code, void *buffer, size_t size, int *result)
{
    struct ksu_kpm_cmd kpm = {
        .control_code = code,
        .arg1 = (uintptr_t)buffer,
        .arg2 = size,
        .result_code = (uintptr_t)result,
    };
    struct ksu_extension_cmd ext = {
        .id = KSU_EXTENSION_KPM, .op = KSU_EXTENSION_IO,
        .user_ptr = (uintptr_t)&kpm,
    };
    return ioctl(fd, KSU_IOCTL_EXTENSION, &ext);
}

int main(void)
{
    int fd = -1;
    /* These are NOT Linux reboot magic values. SukiSU intercepts the request
     * solely to return a driver descriptor; without SukiSU it fails safely. */
    syscall(SYS_reboot, KSU_INSTALL_MAGIC1, KSU_INSTALL_MAGIC2, 0, &fd);
    if (fd < 0) {
        perror("get SukiSU descriptor");
        return 1;
    }
    struct ksu_get_info_cmd info = {0};
    if (ioctl(fd, KSU_IOCTL_GET_INFO, &info) < 0) {
        perror("GET_INFO");
        close(fd);
        return 1;
    }
    printf("driver=%u uapi=%u flags=0x%x\n", info.version, info.uapi_version, info.flags);
    for (unsigned id = 0; id < KSU_EXTENSION_MAX; ++id) {
        struct ksu_extension_cmd ext = {.id = id, .op = KSU_EXTENSION_GET};
        if (ioctl(fd, KSU_IOCTL_EXTENSION, &ext) < 0) {
            perror("EXTENSION_GET");
            close(fd);
            return 1;
        }
        printf("extension=%u supported=0x%x value=%" PRIu64 "\n",
               id, ext.supported, (uint64_t)ext.value);
    }
    char version[256] = {0};
    int result = -1;
    if (query_kpm(fd, SUKISU_KPM_VERSION, version, sizeof(version), &result) < 0 || result != 0) {
        fprintf(stderr, "KPM_VERSION: result=%d errno=%d\n", result, errno);
        close(fd);
        return 1;
    }
    printf("kpm_version=%s result=%d\n", version, result);
    result = -1;
    if (query_kpm(fd, SUKISU_KPM_NUM, NULL, 0, &result) < 0 || result < 0) {
        fprintf(stderr, "KPM_NUM: result=%d errno=%d\n", result, errno);
        close(fd);
        return 1;
    }
    printf("kpm_module_count=%d\n", result);
    close(fd);
    return 0;
}
