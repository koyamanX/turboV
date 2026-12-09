#include "libgloss_turboV.h"

void sys_exit(int status) {
_sys_exit2:
	goto _sys_exit2;
}

void _exit(int status) {
	sys_exit(status);
}
