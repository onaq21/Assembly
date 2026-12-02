.model small
.stack 256

.data
    child_path       db 'child.exe', 0

    msg_start        db 'Program started: Running another program N times', 0Dh, 0Ah, '$'
    msg_parsing      db 'Parsing command line arguments...', 0Dh, 0Ah, '$'
    msg_count        db 'Number of launches: $'
    msg_shrink       db 'Freeing memory for child program...', 0Dh, 0Ah, '$'
    msg_launch       db 'Launching program, run #: $'
    msg_finished     db 'Program finished, run #: $'
    msg_newline      db 0Dh, 0Ah, '$'
    msg_done         db 'Operation completed successfully', 0Dh, 0Ah, '$'

    err_no_args      db 'Error: Number of launches not specified', 0Dh, 0Ah, '$'
    err_not_number   db 'Error: Argument is not a number', 0Dh, 0Ah, '$'
    err_range        db 'Error: Number must be in range 1..255', 0Dh, 0Ah, '$'
    err_memory       db 'Error: Unable to resize memory block, DOS error code: $'
    err_exec         db 'Error: Unable to launch program, DOS error code: $'

    psp_seg          dw 0
    run_count        dw 0
    cur_run          dw 0
    save_ss          dw 0
    save_sp          dw 0

    epb              dw 0
                     dw offset cmd_tail
    epb_cmd_seg      dw 0
                     dw 5Ch
    epb_fcb1_seg     dw 0
                     dw 6Ch
    epb_fcb2_seg     dw 0

    cmd_tail         db 0
    cmd_text         db 126 dup(0Dh)

.code

print_str macro str_ptr
    mov ah, 09h
    lea dx, str_ptr
    int 21h
endm

start:
    mov ax, @data
    mov ds, ax
    mov psp_seg, es

    print_str msg_start
    print_str msg_parsing

    mov es, psp_seg
    mov si, 81h
    mov cl, es:[80h]
    xor ch, ch
    cmp cx, 0
    jne skip_spaces
    jmp no_arguments

skip_spaces:
    mov al, es:[si]
    cmp al, ' '
    je  next_space
    cmp al, 09h
    je  next_space
    jmp parse_start

next_space:
    inc si
    loop skip_spaces
    jmp no_arguments

parse_start:
    xor bx, bx
    xor dx, dx

parse_loop:
    mov al, es:[si]
    cmp al, 0Dh
    je  parse_end
    cmp al, ' '
    je  parse_end
    cmp al, 09h
    je  parse_end
    cmp al, '0'
    jae check_upper
    jmp bad_number

check_upper:
    cmp al, '9'
    jbe digit_ok
    jmp bad_number

digit_ok:
    sub al, '0'
    xor ah, ah
    mov di, ax
    mov ax, bx
    shl ax, 1
    shl bx, 3
    add bx, ax
    add bx, di
    cmp bx, 255
    jbe range_ok
    jmp bad_range

range_ok:
    inc dx
    inc si
    dec cx
    jnz parse_loop

parse_end:
    cmp dx, 0
    jne check_min
    jmp no_arguments

check_min:
    cmp bx, 1
    jae number_ok
    jmp bad_range

number_ok:
    mov run_count, bx

    cmp cx, 0
    je  tail_set
    cmp byte ptr es:[si], ' '
    jne tail_clamp
    inc si
    dec cx
tail_clamp:
    cmp cx, 125
    jbe tail_set
    mov cx, 125
tail_set:
    mov cmd_tail, cl
    lea di, cmd_text
tail_copy:
    jcxz tail_done
    mov al, es:[si]
    mov [di], al
    inc si
    inc di
    loop tail_copy
tail_done:

    print_str msg_count
    mov ax, run_count
    call print_dec
    print_str msg_newline

    print_str msg_shrink
    mov ax, ss
    add ax, 10h
    sub ax, psp_seg
    mov bx, ax
    mov es, psp_seg
    mov ah, 4Ah
    int 21h
    jnc memory_ok
    jmp error_memory

memory_ok:
    mov ax, ds
    mov epb_cmd_seg, ax
    mov ax, psp_seg
    mov epb_fcb1_seg, ax
    mov epb_fcb2_seg, ax
    mov cur_run, 1

run_loop:
    print_str msg_launch
    mov ax, cur_run
    call print_dec
    print_str msg_newline

    mov save_ss, ss
    mov save_sp, sp
    mov ax, ds
    mov es, ax
    lea dx, child_path
    lea bx, epb
    mov ax, 4B00h
    int 21h

    mov bx, @data
    mov ds, bx
    cli
    mov ss, save_ss
    mov sp, save_sp
    sti
    jnc run_ok
    jmp error_exec

run_ok:
    print_str msg_finished
    mov ax, cur_run
    call print_dec
    print_str msg_newline

    mov ax, cur_run
    inc ax
    mov cur_run, ax
    cmp ax, run_count
    ja  all_done
    jmp run_loop

all_done:
    print_str msg_done
    jmp exit_success

no_arguments:
    print_str err_no_args
    jmp exit_error

bad_number:
    print_str err_not_number
    jmp exit_error

bad_range:
    print_str err_range
    jmp exit_error

error_memory:
    push ax
    print_str err_memory
    pop ax
    call print_dec
    print_str msg_newline
    jmp exit_error

error_exec:
    push ax
    print_str err_exec
    pop ax
    call print_dec
    print_str msg_newline
    jmp exit_error

exit_error:
    mov ax, 4C01h
    int 21h

exit_success:
    mov ax, 4C00h
    int 21h

print_dec proc
    push ax
    push bx
    push cx
    push dx

    xor cx, cx
    mov bx, 10

div_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne div_loop

print_digits_loop:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop print_digits_loop

    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_dec endp

end start