#include <stdio.h>
#include <zlib.h>

int main(void) {
    printf("hello-autotools OK: zlib %s\n", zlibVersion());
    return 0;
}
