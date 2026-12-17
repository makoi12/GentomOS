#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: gentom-launcher <apk|run|android-init|install> [args...]\n");
        return EXIT_FAILURE;
    }
    if (strcmp(argv[1], "apk") == 0 && argc >= 3) {
        execl("/usr/local/bin/gentom-apk-installer", "gentom-apk-installer", argv[2], (char *)NULL);
    } else if (strcmp(argv[1], "run") == 0 && argc >= 3) {
        execl("/usr/local/bin/gentom-run", "gentom-run", argv[2], (char *)NULL);
    } else if (strcmp(argv[1], "android-init") == 0) {
        execl("/usr/local/bin/gentom-android-setup", "gentom-android-setup", (char *)NULL);
    } else if (strcmp(argv[1], "install") == 0) {
        execl("/usr/local/bin/gentom-install", "gentom-install", (char *)NULL);
    }
    perror("execl failed");
    return EXIT_FAILURE;
}
