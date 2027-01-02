/* struct termio, which glibc 2.42 dropped; the kernel still has TCGETA and TCSETA. */
#ifndef YOICORE_TERMIO_H
#define YOICORE_TERMIO_H
#include <termios.h>
#include <sys/ioctl.h>
#define NCC 8
struct termio {
	unsigned short c_iflag, c_oflag, c_cflag, c_lflag;
	unsigned char c_line, c_cc[NCC];
};
/* glibc's B9600 is now the plain number; c_cflag holds the kernel's code. */
#undef B9600
#define B9600 0000015
#endif
