# 形式化验证的 RISC-V 微内核

本项目是一个使用 Coq 进行形式化验证的 RISC-V 微内核操作系统，支持进程调度、内存管理和系统调用。

## 项目特性

### 微内核架构
- **轻量级设计**：核心功能最小化，服务运行在用户空间
- **模块化**：进程管理、调度器、内存管理各自独立
- **安全隔离**：通过硬件机制实现内核与用户空间隔离

### 进程管理
- 支持最多 64 个并发进程
- 进程状态：Free、Ready、Running、Waiting、Zombie
- 上下文切换：保存/恢复完整的寄存器上下文
- 进程创建与销毁接口

### 调度算法
- **轮转调度 (Round-Robin)**
  - 固定时间片（默认 10 个 tick）
  - 公平性保证：每个就绪进程获得相等的 CPU 时间
  - 无饥饿性：就绪进程最终都会被调度执行

### 系统调用接口
通过 RISC-V `ecall` 指令触发：
- `sys_read`  - 从文件描述符读取数据
- `sys_write` - 向文件描述符写入数据
- `sys_exit`  - 终止当前进程
- `sys_fork`  - 创建子进程（预留接口）

## 项目结构

```
k100/
├── src/                     # 内核源代码
│   ├── boot.s              # 启动入口（汇编）
│   ├── kernel.c            # 内核主函数和 UART 驱动
│   ├── proc.c              # 进程管理
│   ├── context.s           # 上下文切换（汇编）
│   └── syscall.c           # 系统调用处理
├── include/                 # 头文件
│   ├── types.h             # 基本类型定义
│   ├── proc.h              # 进程管理接口
│   ├── syscall.h           # 系统调用接口
│   └── user_syscall.h      # 用户态系统调用包装
├── coq/                     # Coq 形式化验证
│   ├── ProcessModel.v      # 进程模型定义
│   ├── RoundRobin.v        # 调度算法与公平性证明
│   └── MemoryModel.v       # 内存管理模型
├── build/                   # 构建输出目录
├── linker.ld               # 链接脚本
├── Makefile                # 构建系统
└── README.md               # 本文档
```

## Coq 形式化验证

### 进程模型 (ProcessModel.v)
- **进程状态机**：5 种状态的形式化定义
- **进程列表操作**：查找、替换、过滤等操作
- **已证明定理**：
  - `eq_state_refl`：状态相等的自反性
  - `eq_state_sym`：状态相等的对称性
  - `replace_preserves_length`：替换操作保持列表长度
  - `find_in_replace`：替换后仍可找到原进程

### 轮转调度 (RoundRobin.v)
- **调度状态**：进程列表、当前进程索引、最大进程数
- **调度步骤**：`round_robin_step` 单步调度函数
- **待证明性质**：
  - `no_starvation_theorem`：无饥饿性
  - `round_robin_is_fair`：公平性
  - `time_slice_bounded`：时间片边界
  - `cpu_time_monotonic`：CPU 时间单调递增
  - `context_switch_correctness`：上下文切换正确性

### 内存管理 (MemoryModel.v)
- **页式管理**：4KB 页面，共 1024 页
- **页分配/释放**：`alloc_page` / `free_page`
- **堆分配**：基于 first-fit 的 malloc 实现
- **已证明定理**：
  - `init_memory_correct`：内存初始化正确性
  - `init_memory_all_free`：初始所有页空闲
  - `alloc_page_decreases_free`：分配减少空闲页数
  - `free_page_increases_free`：释放增加空闲页数

## 编译与运行

### 环境要求
- RISC-V 交叉编译工具链：`riscv64-unknown-elf-gcc`
- Coq 定理证明器：`coqc`
- QEMU 模拟器：`qemu-system-riscv64`

### 编译内核
```bash
make all
```

### 验证 Coq 证明
```bash
make coq
# 或
make proof
```

### 在 QEMU 中运行
```bash
make run
```

### 清理构建
```bash
make clean
```

## 系统调用使用示例

用户程序可以通过 `user_syscall.h` 中的包装函数使用系统调用：

```c
#include "user_syscall.h"

void user_main(void) {
    const char *msg = "Hello, Kernel!\n";
    write(1, msg, 15);
    exit(0);
}
```

系统调用通过 RISC-V 的 `ecall` 指令触发，约定：
- `a7`：系统调用号
- `a0-a2`：参数
- `a0`：返回值

## 技术细节

### 上下文切换
使用汇编实现的 `context_switch` 函数保存/恢复：
- 31 个通用寄存器
- 栈指针、返回地址、线程指针
- 遵循 RISC-V Calling Convention

### 陷阱处理
系统调用和异常通过 `mtvec` 寄存器注册的 `trap_entry` 处理：
1. 保存所有寄存器到栈上
2. 调用 C 语言处理函数 `handle_syscall`
3. 恢复寄存器并执行 `mret`

### 内存布局
- `0x80000000`：内核代码起始地址（QEMU virt 机器约定）
- `.text`：代码段（4KB 对齐）
- `.rodata`：只读数据（4KB 对齐）
- `.data`：数据段（4KB 对齐）
- `.bss`：未初始化数据（4KB 对齐）
- `.heap`：内核堆（1MB）

## 扩展功能建议

1. **虚拟内存管理**：实现 SV39 页表机制
2. **中断处理**：支持外部中断和定时器中断
3. **文件系统**：实现简单的 RAMFS
4. **IPC 机制**：消息队列、信号量
5. **多核支持**：SMP 调度
6. **更完整的 Coq 证明**：补全所有 `Admitted` 定理的证明

## 许可证

本项目用于教育和研究目的。
