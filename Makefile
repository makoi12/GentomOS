CC ?= gcc
CFLAGS ?= -O2 -Wall -Wextra

.PHONY: all build-c iso zip clean check-deps

all: build-c

build-c:
	$(CC) $(CFLAGS) src/integration/launcher.c -o gentom-launcher

iso:
	sudo bash ./build.sh

zip:
	zip -r GentomOS-v0.17.zip . -x "build/*" "dist/*" ".git/*"

check-deps:
	@for cmd in debootstrap mksquashfs xorriso grub-mkrescue gcc python3; do \
		command -v $$cmd >/dev/null || { echo "Missing: $$cmd"; exit 1; }; \
	done
	@echo "All host build dependencies satisfied."

clean:
	rm -rf build dist gentom-launcher GentomOS-v0.17.zip
