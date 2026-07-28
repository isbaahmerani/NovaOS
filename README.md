# NovaOS

**An educational operating system concepts simulator built in 8086 Assembly (EMU8086).**

> ⚠️ NovaOS is a *simulator*, not a real operating system. It runs as a DOS-style program inside EMU8086 and does not perform real hardware boot, real memory-mapped I/O, or real preemptive multitasking. It exists to demonstrate — and let you interact with — core OS concepts: process scheduling, memory allocation, authentication, and command-line interfaces.

---

## 🎯 Why I built this

I wanted to build something that went beyond typical coursework assignments — a project that would actually demonstrate real computer science fundamentals rather than just following a tutorial. Assembly forces you to implement everything by hand: memory allocation, process scheduling, string handling, all without any of the abstractions higher-level languages give you for free. NovaOS is the result — a hands-on way to show, not just describe, an understanding of how operating systems work under the hood.

---

## ✨ Features

| Module | Description | Status |
|---|---|---|
| Boot Sequence | Simulated startup sequence | ✅ Done |
| Login | Username/password auth, 3-attempt lockout | ✅ Done |
| Command Terminal | Parses and dispatches typed commands | ✅ Done |
| Memory Allocator | First-fit allocation with fragmentation tracking | ✅ Done |
| Round-Robin Scheduler | Simulated multitasking between 3 tasks | ✅ Done |
| System Info Panel | INFO command showing architecture, allocator, and scheduler details | ✅ Done |

---

## 🏗️ Architecture

```
Boot Sequence
     │
     ▼
 Login (auth)
     │
     ▼
Command Terminal ──┬── Memory Allocator
                    ├── Scheduler
                    └── System Info
```

---

## 🧠 Concepts demonstrated

- DOS interrupts (`INT 21h` — string I/O, buffered keyboard input) and BIOS interrupts (`INT 10h`, `INT 16h`)
- Manual string handling (no built-in string type in assembly — comparison, termination, and buffers are all hand-written)
- First-fit memory allocation algorithm
- Round-robin process scheduling
- Stack-based procedure calls and register management

---

## 🚀 Running it

1. Install [EMU8086](https://emu8086-microprocessor-emulator.en.softonic.com/) *(or whichever emulator/assembler you settle on)*
2. Open `NovaOS.asm`
3. Compile and run
4. Login with `admin` / `1234`
5. Type `HELP` at the `NovaOS>` prompt to see available commands

---

## 📁 Project structure

```
NovaOS/
├── NovaOS.asm      main assembly source file
└── README.md
```

*(As the project grows, this will be reorganized into `src/`, `docs/`, and `screenshots/` folders.)*

---

## ⚠️ Known limitations

- Runs inside EMU8086, not on real hardware or a real bootloader
- Credentials are hardcoded (not a real auth system — noted intentionally, not an oversight)
- Memory allocator operates on a simulated byte array, not physical RAM

---

## 🗺️ Roadmap

- [x] Real first-fit memory allocator with fragmentation stats
- [x] Round-robin scheduler with visible task switching
- [x] System info panel
- [ ] v2.0: NASM + QEMU port with a real bootloader stage

---

## 📄 License

This project is licensed under the MIT License — free to use, copy, and modify, with credit appreciated.
