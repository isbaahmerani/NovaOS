; ============================================
; NovaOS v0.2 - Terminal + Memory Allocator
; Boot Screen -> Login -> Terminal
;   Commands: HELP, EXIT, ALLOC <n>, FREE <n>, MEM
; Target: EMU8086 (16-bit, DOS interrupts)
; ============================================

.MODEL SMALL
.STACK 100h

MEM_SIZE EQU 64        ; simulated memory = 64 blocks

.DATA
    ; ---- Boot screen text ----
    msgBoot1     DB "NovaOS v0.2", 13, 10, "$"
    msgBoot2     DB "Loading...", 13, 10, "$"
    msgBoot3     DB "Checking Memory...", 13, 10, "$"
    msgBoot4     DB "Boot Successful.", 13, 10, 13, 10, "$"

    ; ---- Login ----
    msgUser      DB "Username: $"
    msgPass      DB 13, 10, "Password: $"
    msgDenied    DB 13, 10, "Access Denied. Try again.", 13, 10, "$"
    msgWelcome   DB 13, 10, 13, 10, "Login successful. Welcome, Admin.", 13, 10, "$"
    msgLocked    DB 13, 10, "Too many failed attempts. System locked.", 13, 10, "$"

    correctUser  DB "admin$"
    correctPass  DB "1234$"

    userBuf      DB 20, 0
                 DB 20 DUP('$')
    passBuf      DB 20, 0
                 DB 20 DUP('$')

    attempts     DB 0

    ; ---- Terminal ----
    msgPrompt    DB 13, 10, "NovaOS> $"
    msgHelp      DB 13, 10, "Available commands:", 13, 10
                 DB "  HELP        - show this list", 13, 10
                 DB "  ALLOC <n>   - allocate n blocks of memory", 13, 10
                 DB "  FREE <n>    - free n blocks of memory", 13, 10
                 DB "  MEM         - show memory map", 13, 10
                 DB "  EXIT        - shut down NovaOS", 13, 10, "$"
    msgUnknown   DB 13, 10, "Kernel Error: Unrecognized command.", 13, 10, "$"
    msgShutdown  DB 13, 10, "Saving session...", 13, 10
                 DB "Stopping processes...", 13, 10
                 DB "Goodbye.", 13, 10, "$"

    cmdBuf       DB 30, 0
                 DB 30 DUP('$')

    cmdHelp      DB "HELP$"
    cmdExit      DB "EXIT$"
    cmdAlloc     DB "ALLOC$"
    cmdFree      DB "FREE$"
    cmdMem       DB "MEM$"

    argPtr       DW 0
    emptyStr     DB "$"

    ; ---- Memory allocator ----
    memMap       DB MEM_SIZE DUP(0)   ; 0 = free, 1 = occupied

    msgAllocOK   DB 13, 10, "Allocated successfully using First-Fit.", 13, 10, "$"
    msgAllocFail DB 13, 10, "Kernel Error: Not enough contiguous free memory (fragmentation).", 13, 10, "$"
    msgFreeOK    DB 13, 10, "Memory freed.", 13, 10, "$"
    msgFreeFail  DB 13, 10, "Kernel Error: No matching allocated block of that size found.", 13, 10, "$"
    msgMemHeader DB 13, 10, "Memory Map (64 blocks):", 13, 10, "$"
    msgUsedLabel DB 13, 10, "Used: $"
    msgFreeLabel DB "   Free: $"

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    CALL BOOT_SEQUENCE
    CALL LOGIN_SEQUENCE
    CALL TERMINAL_LOOP

    MOV AH, 4Ch
    INT 21h
MAIN ENDP


; ============================================
; BOOT_SEQUENCE
; ============================================
BOOT_SEQUENCE PROC
    LEA DX, msgBoot1
    MOV AH, 09h
    INT 21h
    LEA DX, msgBoot2
    MOV AH, 09h
    INT 21h
    LEA DX, msgBoot3
    MOV AH, 09h
    INT 21h
    LEA DX, msgBoot4
    MOV AH, 09h
    INT 21h
    RET
BOOT_SEQUENCE ENDP


; ============================================
; LOGIN_SEQUENCE
; ============================================
LOGIN_SEQUENCE PROC
    MOV attempts, 0

LOGIN_RETRY:
    LEA DX, msgUser
    MOV AH, 09h
    INT 21h
    LEA DX, userBuf
    MOV AH, 0Ah
    INT 21h

    LEA DX, msgPass
    MOV AH, 09h
    INT 21h
    LEA DX, passBuf
    MOV AH, 0Ah
    INT 21h

    LEA BX, userBuf
    MOV AL, [BX+1]
    MOV BH, 0
    MOV BL, AL
    MOV BYTE PTR [BX+userBuf+2], '$'

    LEA BX, passBuf
    MOV AL, [BX+1]
    MOV BH, 0
    MOV BL, AL
    MOV BYTE PTR [BX+passBuf+2], '$'

    LEA SI, userBuf+2
    LEA DI, correctUser
    CALL STRCMP
    CMP AX, 1
    JNE LOGIN_FAIL

    LEA SI, passBuf+2
    LEA DI, correctPass
    CALL STRCMP
    CMP AX, 1
    JNE LOGIN_FAIL

    LEA DX, msgWelcome
    MOV AH, 09h
    INT 21h
    RET

LOGIN_FAIL:
    INC attempts
    CMP attempts, 3
    JGE LOGIN_LOCKED

    LEA DX, msgDenied
    MOV AH, 09h
    INT 21h
    JMP LOGIN_RETRY

LOGIN_LOCKED:
    LEA DX, msgLocked
    MOV AH, 09h
    INT 21h
    MOV AH, 4Ch
    INT 21h
LOGIN_SEQUENCE ENDP


; ============================================
; STRCMP: SI, DI = '$'-terminated strings
; returns AX = 1 if equal, 0 if not
; ============================================
STRCMP PROC
STRCMP_LOOP:
    MOV AL, [SI]
    MOV BL, [DI]

    CMP AL, '$'
    JE STRCMP_CHECK_DI
    CMP AL, BL
    JNE STRCMP_NOT_EQUAL
    INC SI
    INC DI
    JMP STRCMP_LOOP

STRCMP_CHECK_DI:
    CMP BL, '$'
    JNE STRCMP_NOT_EQUAL
    MOV AX, 1
    RET

STRCMP_NOT_EQUAL:
    MOV AX, 0
    RET
STRCMP ENDP


; ============================================
; UPPER_CASE: converts '$'-terminated string
; at SI to uppercase, in place
; ============================================
UPPER_CASE PROC
    PUSH AX
UPPER_LOOP:
    MOV AL, [SI]
    CMP AL, '$'
    JE UPPER_DONE
    CMP AL, 'a'
    JL UPPER_NEXT
    CMP AL, 'z'
    JG UPPER_NEXT
    SUB AL, 32
    MOV [SI], AL
UPPER_NEXT:
    INC SI
    JMP UPPER_LOOP
UPPER_DONE:
    POP AX
    RET
UPPER_CASE ENDP


; ============================================
; STR2NUM: SI = pointer to digit string
; (stops at '$' or space); returns number in AX
; ============================================
STR2NUM PROC
    PUSH BX
    PUSH DX
    XOR AX, AX
STR2NUM_LOOP:
    MOV BL, [SI]
    CMP BL, '$'
    JE STR2NUM_DONE
    CMP BL, ' '
    JE STR2NUM_DONE
    CMP BL, '0'
    JL STR2NUM_DONE
    CMP BL, '9'
    JG STR2NUM_DONE
    SUB BL, '0'
    MOV BH, 0
    PUSH BX
    MOV DX, 10
    MUL DX
    POP BX
    ADD AX, BX
    INC SI
    JMP STR2NUM_LOOP
STR2NUM_DONE:
    POP DX
    POP BX
    RET
STR2NUM ENDP


; ============================================
; PRINT_NUM: prints AX (0-99) as decimal
; ============================================
PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH DX

    MOV BX, 10
    CMP AX, 10
    JL PRINT_NUM_ONE_DIGIT

    XOR DX, DX
    DIV BX
    PUSH DX
    ADD AL, '0'
    MOV DL, AL
    MOV AH, 02h
    INT 21h
    POP DX
    ADD DL, '0'
    MOV AH, 02h
    INT 21h
    JMP PRINT_NUM_DONE

PRINT_NUM_ONE_DIGIT:
    ADD AL, '0'
    MOV DL, AL
    MOV AH, 02h
    INT 21h

PRINT_NUM_DONE:
    POP DX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP


; ============================================
; ALLOC_MEM: CX = number of blocks requested
; First-fit search over memMap
; ============================================
ALLOC_MEM PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI
    PUSH DI

    CMP CX, 1
    JL ALLOC_BAD
    CMP CX, MEM_SIZE
    JG ALLOC_BAD

    XOR SI, SI      ; scan index
    XOR DX, DX      ; current run length
    XOR BX, BX      ; run start index

ALLOC_SCAN_LOOP:
    CMP SI, MEM_SIZE
    JGE ALLOC_BAD

    LEA DI, memMap
    ADD DI, SI
    MOV AL, [DI]
    CMP AL, 0
    JE ALLOC_FREE_BLOCK

    XOR DX, DX
    INC SI
    JMP ALLOC_SCAN_LOOP

ALLOC_FREE_BLOCK:
    CMP DX, 0
    JNE ALLOC_EXTEND
    MOV BX, SI
ALLOC_EXTEND:
    INC DX
    CMP DX, CX
    JGE ALLOC_FOUND
    INC SI
    JMP ALLOC_SCAN_LOOP

ALLOC_FOUND:
    MOV AX, CX
ALLOC_MARK_LOOP:
    LEA DI, memMap
    ADD DI, BX
    MOV BYTE PTR [DI], 1
    INC BX
    DEC AX
    JNZ ALLOC_MARK_LOOP

    LEA DX, msgAllocOK
    MOV AH, 09h
    INT 21h
    JMP ALLOC_EXIT

ALLOC_BAD:
    LEA DX, msgAllocFail
    MOV AH, 09h
    INT 21h

ALLOC_EXIT:
    POP DI
    POP SI
    POP DX
    POP BX
    POP AX
    RET
ALLOC_MEM ENDP


; ============================================
; FREE_MEM: CX = number of blocks to free
; (simplification: frees the first matching run
;  of CX contiguous occupied blocks it finds -
;  it does not track individual allocations)
; ============================================
FREE_MEM PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI
    PUSH DI

    CMP CX, 1
    JL FREE_BAD
    CMP CX, MEM_SIZE
    JG FREE_BAD

    XOR SI, SI
    XOR DX, DX
    XOR BX, BX

FREE_SCAN_LOOP:
    CMP SI, MEM_SIZE
    JGE FREE_BAD

    LEA DI, memMap
    ADD DI, SI
    MOV AL, [DI]
    CMP AL, 1
    JE FREE_OCC_BLOCK

    XOR DX, DX
    INC SI
    JMP FREE_SCAN_LOOP

FREE_OCC_BLOCK:
    CMP DX, 0
    JNE FREE_EXTEND
    MOV BX, SI
FREE_EXTEND:
    INC DX
    CMP DX, CX
    JGE FREE_FOUND
    INC SI
    JMP FREE_SCAN_LOOP

FREE_FOUND:
    MOV AX, CX
FREE_MARK_LOOP:
    LEA DI, memMap
    ADD DI, BX
    MOV BYTE PTR [DI], 0
    INC BX
    DEC AX
    JNZ FREE_MARK_LOOP

    LEA DX, msgFreeOK
    MOV AH, 09h
    INT 21h
    JMP FREE_EXIT

FREE_BAD:
    LEA DX, msgFreeFail
    MOV AH, 09h
    INT 21h

FREE_EXIT:
    POP DI
    POP SI
    POP DX
    POP BX
    POP AX
    RET
FREE_MEM ENDP


; ============================================
; PRINT_MEM_BAR: prints the 64-block memory map
; as a bar of # (occupied) and . (free)
; ============================================
PRINT_MEM_BAR PROC
    PUSH AX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    LEA DX, msgMemHeader
    MOV AH, 09h
    INT 21h

    XOR SI, SI
    XOR CX, CX      ; used-block counter

PRINT_BAR_LOOP:
    CMP SI, MEM_SIZE
    JGE PRINT_BAR_DONE

    LEA DI, memMap
    ADD DI, SI
    MOV AL, [DI]
    CMP AL, 1
    JE PRINT_OCC

    MOV DL, '.'
    MOV AH, 02h
    INT 21h
    JMP PRINT_BAR_NEXT

PRINT_OCC:
    MOV DL, '#'
    MOV AH, 02h
    INT 21h
    INC CX

PRINT_BAR_NEXT:
    INC SI
    JMP PRINT_BAR_LOOP

PRINT_BAR_DONE:
    LEA DX, msgUsedLabel
    MOV AH, 09h
    INT 21h
    MOV AX, CX
    CALL PRINT_NUM

    LEA DX, msgFreeLabel
    MOV AH, 09h
    INT 21h
    MOV AX, MEM_SIZE
    SUB AX, CX
    CALL PRINT_NUM

    MOV DL, 13
    MOV AH, 02h
    INT 21h
    MOV DL, 10
    MOV AH, 02h
    INT 21h

    POP DI
    POP SI
    POP DX
    POP CX
    POP AX
    RET
PRINT_MEM_BAR ENDP


; ============================================
; TERMINAL_LOOP
; ============================================
TERMINAL_LOOP PROC
TERM_READ:
    LEA DX, msgPrompt
    MOV AH, 09h
    INT 21h

    LEA DX, cmdBuf
    MOV AH, 0Ah
    INT 21h

    ; null-terminate typed command with '$'
    LEA BX, cmdBuf
    MOV AL, [BX+1]
    MOV BH, 0
    MOV BL, AL
    MOV BYTE PTR [BX+cmdBuf+2], '$'

    ; case-insensitive: uppercase everything typed
    LEA SI, cmdBuf+2
    CALL UPPER_CASE

    ; split into command word + argument on first space
    LEA SI, cmdBuf+2
    MOV argPtr, OFFSET emptyStr

SPLIT_LOOP:
    MOV AL, [SI]
    CMP AL, '$'
    JE SPLIT_DONE
    CMP AL, ' '
    JNE SPLIT_NEXT
    MOV BYTE PTR [SI], '$'
    INC SI
    MOV argPtr, SI
    JMP SPLIT_DONE
SPLIT_NEXT:
    INC SI
    JMP SPLIT_LOOP
SPLIT_DONE:

    LEA SI, cmdBuf+2
    LEA DI, cmdHelp
    CALL STRCMP
    CMP AX, 1
    JE TERM_HELP

    LEA SI, cmdBuf+2
    LEA DI, cmdExit
    CALL STRCMP
    CMP AX, 1
    JE TERM_EXIT

    LEA SI, cmdBuf+2
    LEA DI, cmdAlloc
    CALL STRCMP
    CMP AX, 1
    JE TERM_ALLOC

    LEA SI, cmdBuf+2
    LEA DI, cmdFree
    CALL STRCMP
    CMP AX, 1
    JE TERM_FREE

    LEA SI, cmdBuf+2
    LEA DI, cmdMem
    CALL STRCMP
    CMP AX, 1
    JE TERM_MEM

    LEA DX, msgUnknown
    MOV AH, 09h
    INT 21h
    JMP TERM_READ

TERM_HELP:
    LEA DX, msgHelp
    MOV AH, 09h
    INT 21h
    JMP TERM_READ

TERM_ALLOC:
    MOV SI, argPtr
    CALL STR2NUM
    MOV CX, AX
    CALL ALLOC_MEM
    CALL PRINT_MEM_BAR
    JMP TERM_READ

TERM_FREE:
    MOV SI, argPtr
    CALL STR2NUM
    MOV CX, AX
    CALL FREE_MEM
    CALL PRINT_MEM_BAR
    JMP TERM_READ

TERM_MEM:
    CALL PRINT_MEM_BAR
    JMP TERM_READ

TERM_EXIT:
    LEA DX, msgShutdown
    MOV AH, 09h
    INT 21h
    RET
TERMINAL_LOOP ENDP

END MAIN
