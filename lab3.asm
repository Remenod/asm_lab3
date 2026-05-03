default rel
global _start

section .text
_start:
    xor r12, r12 ; a
    xor r13, r13 ; b
    xor r14, r14 ; sign
    xor r15, r15 ; sym_counter

	mov rax, 1
	mov rdi, 1
	mov rsi, a_msg
	mov rdx, a_msg_len
	syscall

.parse_a:
    mov rax, 0
    mov rdi, 0
    mov rsi, buf
    mov rdx, 1
    syscall

    test rax, rax  ; EOF or error
    jle .done_parsing_a

    movzx rbx, byte [buf]

    cmp bl, 10 ; EOL
    je .done_parsing_a

    cmp bl, '-'
    jne .not_negative_a

    test r15, r15       ; minus must be first
    jnz .op_is_invalid

    test r14, r14       ; minus already consumed
    jnz .op_is_invalid

    mov r14, 1
    jmp .parse_a

.not_negative_a:
    cmp bl, '0'
    jl .op_is_invalid

    cmp bl, '9'
    jg .op_is_invalid

    test r15, r15
    jz .process_digit_a
    test r12, r12
    jz .op_is_invalid

.process_digit_a:
    sub bl, '0'
    imul r12, r12, 10
    add r12, rbx

    inc r15
    jmp .parse_a

.done_parsing_a:
    test r15, r15       ; did we read a single digit
    jz .op_is_invalid

    test r14, r14		; is its negative
    jz .b_prompt

    test r12, r12       ; -0 check
    jz .op_is_invalid

    neg r12

.b_prompt:
	xor r14, r14
	xor r15, r15

	xor r14, r14 ; clear sign flag
	mov rax, 1
	mov rdi, 1
	mov rsi, b_msg
	mov rdx, b_msg_len
	syscall


.parse_b:
    mov rax, 0
    mov rdi, 0
    mov rsi, buf
    mov rdx, 1
    syscall

    test rax, rax  ; EOF or error
    jle .done_parsing_b

    movzx rbx, byte [buf]

    cmp bl, 10 ; EOL
    je .done_parsing_b

    cmp bl, '-'
    jne .not_negative_b

    test r15, r15       ; minus must be first
    jnz .op_is_invalid

    test r14, r14       ; minus already consumed
    jnz .op_is_invalid

    mov r14, 1
    jmp .parse_b

.not_negative_b:
    cmp bl, '0'
    jl .op_is_invalid

    cmp bl, '9'
    jg .op_is_invalid

    test r15, r15
    jz .process_digit_b
    test r13, r13
    jz .op_is_invalid

.process_digit_b:
    sub bl, '0'
    imul r13, r13, 10
    add r13, rbx

    inc r15
    jmp .parse_b

.done_parsing_b:
    test r15, r15       ; did we read a single digit
    jz .op_is_invalid

    test r14, r14		; is its negative
    jz .op_prompt

    test r13, r13       ; -0 check
    jz .op_is_invalid

    neg r13



.op_prompt:
; ---- operation enter ----
	mov rax, 1
	mov rdi, 1
	mov rsi, op_msg
	mov rdx, op_msg_len
	syscall

	mov rax, 0
	mov rdi, 0
	mov rsi, buf
	mov rdx, 2
	syscall

    movzx rbx, byte [buf+1]
    cmp bl, 10
    jne .op_is_invalid

    movzx rbx, byte [buf]

	cmp bl, '+'
    jne .not_plus

    add r12, r13
    jmp .check_sign

.not_plus:
    cmp bl, '-'
    jne .op_is_invalid

    sub r12, r13
    jmp .check_sign

.check_sign:
    test r12, r12
    js .is_negative_res ; Jump if Sign

.is_positive_res:
    mov r14, 0
    jmp .op_is_valid

.is_negative_res:
    neg r12
    mov r14, 1
    jmp .op_is_valid

.op_is_invalid:
    mov rax, 1
    mov rdi, 1
    mov rsi, inv_msg
    mov rdx, inv_msg_len
    syscall

    cmp bl, 10
    je .exit
    jmp .flush_exit

.op_is_valid:

;---pre unparse-----
    mov rax, r12     ; for div
    mov rsi, buf
    add rsi, 63
    mov byte [rsi], 10
    dec rsi
    mov rcx, 1   ; symbol counter

.unparse_loop:
    xor rdx, rdx   ; for div (rdx:rax)
    mov rbx, 10
    div rbx      ; rax = rax / 10     rdx = rax % 10

    add dl, '0'
    mov [rsi], dl
    dec rsi
    inc rcx

    test rax, rax
    jnz .unparse_loop


; ---- write to output ----
	test r14, r14
    jnz .negative_result

.positive_result:
    inc rsi
	jmp .write_output

.negative_result:
	mov byte [rsi], '-'
	inc rcx

.write_output:
    mov rax, 1
    mov rdi, 1
    ; rsi already right
    mov rdx, rcx
    syscall

.exit:
    mov rax, 60            ; sys_exit
    xor rdi, rdi           ; EXIT_SUCCESS
    syscall

.flush_exit:
    cmp byte [buf], 10
    je .exit

	test rax, rax  ; EOF or error
    jle .exit

    mov rax, 0
    mov rdi, 0
    mov rsi, buf
    mov rdx, 1
    syscall
    jmp .flush_exit

section .data
	a_msg db "A="
	a_msg_len equ $ - a_msg

	b_msg db "B="
	b_msg_len equ $ - b_msg

	op_msg db "Enter operation (+ | -): "
	op_msg_len equ $ - op_msg

	inv_msg db "Invalid input!", 10
	inv_msg_len equ $ - inv_msg

section .bss
    buf resb 64
