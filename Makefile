CROSS_COMPILE = riscv64-unknown-elf-
CC = $(CROSS_COMPILE)gcc
LD = $(CROSS_COMPILE)ld
OBJCOPY = $(CROSS_COMPILE)objcopy
COQC = coqc

CFLAGS = -Wall -Wextra -O2 -ffreestanding -mcmodel=medany -march=rv64gc -mabi=lp64
CFLAGS += -Iinclude
LDFLAGS = -T linker.ld -nostdlib

COQFLAGS = -R coq Kernel

SRC_DIR = src
BUILD_DIR = build
COQ_DIR = coq

C_SRCS = $(wildcard $(SRC_DIR)/*.c)
ASM_SRCS = $(wildcard $(SRC_DIR)/*.s)
COQ_SRCS = $(wildcard $(COQ_DIR)/*.v)

C_OBJS = $(patsubst $(SRC_DIR)/%.c, $(BUILD_DIR)/%.o, $(C_SRCS))
ASM_OBJS = $(patsubst $(SRC_DIR)/%.s, $(BUILD_DIR)/%.o, $(ASM_SRCS))
COQ_VOS = $(patsubst $(COQ_DIR)/%.v, $(COQ_DIR)/%.vo, $(COQ_SRCS))

KERNEL_ELF = $(BUILD_DIR)/kernel.elf
KERNEL_BIN = $(BUILD_DIR)/kernel.bin

.PHONY: all clean coq proof run

all: $(KERNEL_BIN) coq

$(KERNEL_BIN): $(KERNEL_ELF)
	$(OBJCOPY) -O binary $< $@

$(KERNEL_ELF): $(C_OBJS) $(ASM_OBJS)
	$(LD) $(LDFLAGS) -o $@ $^

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.c
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.s
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

coq: $(COQ_VOS)

$(COQ_DIR)/%.vo: $(COQ_DIR)/%.v
	$(COQC) $(COQFLAGS) $<

proof: coq
	@echo "=== All Coq proofs verified successfully ==="

run: $(KERNEL_BIN)
	@echo "Booting kernel in QEMU..."
	qemu-system-riscv64 -machine virt -nographic -kernel $(KERNEL_BIN)

clean:
	rm -rf $(BUILD_DIR)
	rm -f $(COQ_DIR)/*.vo $(COQ_DIR)/*.glob
