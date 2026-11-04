.model small
.stack 100h

.data
    msg_title        db "Bitwise logical operations on 16-bit hex integers", 0Dh, 0Ah
                     db "=================================================", 0Dh, 0Ah, "$"

    msg_prompt_a     db "Enter number A (HEX, e.g. 1A2F, 7FFF, -5B): $"
    msg_prompt_b     db "Enter number B (HEX, e.g. 00FF, -1): $"
    
    msg_res_not_a    db 0Dh, 0Ah, "--- Results ---", 0Dh, 0Ah
                     db "NOT A   = $"
    msg_res_not_b    db 0Dh, 0Ah, "NOT B   = $"
    msg_res_and      db 0Dh, 0Ah, "A AND B = $"
    msg_res_or       db 0Dh, 0Ah, "A OR B  = $"
    msg_res_xor      db 0Dh, 0Ah, "A XOR B = $"

    msg_err_empty    db 0Dh, 0Ah, "Error: Empty input", 0Dh, 0Ah, "$"
    msg_err_sign     db 0Dh, 0Ah, "Error: No digits after the sign", 0Dh, 0Ah, "$"
    msg_err_format   db 0Dh, 0Ah, "Error: Invalid character. Use 0-9, A-F, a-f. Sign (+ or -) only first", 0Dh, 0Ah, "$"
    msg_err_overflow db 0Dh, 0Ah, "Error: 16-bit grid overflow", 0Dh, 0Ah, "$"
    msg_reenter      db "Try again: $"

    num_a            dw ?
    num_b            dw ?
    curr_val         dw ?
    is_neg           db ?

    input_buf        db 7
    input_len        db 0
    input_chars      db 7 dup(0)

.code

main proc
    mov ax, @data
    mov ds, ax

    lea dx, msg_title
    call print_str

    lea dx, msg_prompt_a
    call print_str
    call read_hex16
    mov [num_a], ax

    lea dx, msg_prompt_b
    call print_str
    call read_hex16
    mov [num_b], ax

    lea dx, msg_res_not_a
    mov ax, [num_a]
    not ax
    call print_res

    lea dx, msg_res_not_b
    mov ax, [num_b]
    not ax
    call print_res

    lea dx, msg_res_and
    mov ax, [num_a]
    and ax, [num_b]
    call print_res

    lea dx, msg_res_or
    mov ax, [num_a]
    or ax, [num_b]
    call print_res

    lea dx, msg_res_xor
    mov ax, [num_a]
    xor ax, [num_b]
    call print_res

    mov ax, 4C00h
    int 21h
main endp

read_hex16 proc near
input_start:
    lea dx, input_buf
    mov ah, 0Ah
    int 21h
    call print_crlf

    mov cl, [input_len]
    xor ch, ch
    jcxz on_empty_err

    lea si, input_chars
    mov [is_neg], 0
    mov [curr_val], 0

    mov al, [si]
    cmp al, '-'
    jne check_plus_sign
    mov [is_neg], 1
    inc si
    dec cx
    jcxz on_sign_err
    jmp parse_loop

check_plus_sign:
    cmp al, '+'
    jne parse_loop
    inc si
    dec cx
    jcxz on_sign_err

parse_loop:
    mov al, [si]
    inc si

    cmp al, '0'
    jb  on_format_err
    cmp al, '9'
    jbe char_is_digit
    cmp al, 'A'
    jb  check_lower_case
    cmp al, 'F'
    jbe char_is_upper
check_lower_case:
    cmp al, 'a'
    jb  on_format_err
    cmp al, 'f'
    ja  on_format_err
    sub al, 'a' - 10
    jmp digit_converted

char_is_upper:
    sub al, 'A' - 10
    jmp digit_converted

char_is_digit:
    sub al, '0'

digit_converted:
    mov bl, al
    xor bh, bh

    mov ax, [curr_val]
    mov dx, 16
    mul dx
    jc  on_overflow_err

    add ax, bx
    jc  on_overflow_err

    mov [curr_val], ax
    loop parse_loop

    mov ax, [curr_val]
    cmp [is_neg], 1
    jne finish_unsigned_check

    cmp ax, 8000h
    ja  on_overflow_err
    neg ax
    ret

finish_unsigned_check:
    ret

on_empty_err:
    lea dx, msg_err_empty
    jmp show_error

on_sign_err:
    lea dx, msg_err_sign
    jmp show_error

on_format_err:
    lea dx, msg_err_format
    jmp show_error

on_overflow_err:
    lea dx, msg_err_overflow

show_error:
    call print_str
    lea dx, msg_reenter
    call print_str
    jmp input_start
read_hex16 endp

print_hex16 proc near
    push ax
    push bx
    push cx
    push dx

    mov bx, 16
    mov cx, 4

extract_digits:
    xor dx, dx
    div bx
    push dx
    loop extract_digits

    mov cx, 4
print_digits:
    pop dx
    cmp dl, 9
    jbe print_num_char
    add dl, 'A' - 10
    jmp emit_char

print_num_char:
    add dl, '0'

emit_char:
    mov ah, 02h
    int 21h
    loop print_digits

    mov dl, 'h'
    mov ah, 02h
    int 21h

    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_hex16 endp

print_res proc near
    call print_str
    call print_hex16
    ret
print_res endp

print_str proc near
    push ax
    mov ah, 09h
    int 21h
    pop ax
    ret
print_str endp

print_crlf proc near
    push ax
    push dx
    mov dl, 0Dh
    mov ah, 02h
    int 21h
    mov dl, 0Ah
    mov ah, 02h
    int 21h
    pop dx
    pop ax
    ret
print_crlf endp

end main