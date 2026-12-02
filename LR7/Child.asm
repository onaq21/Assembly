.model small
.stack 100h

.data
    msg_run     db 'Child program is running', 0Dh, 0Ah, '$'
    msg_par     db 'Parameter: $'
    msg_none    db 'No parameter', 0Dh, 0Ah, '$'
    msg_nl      db 0Dh, 0Ah, '$'

.code
start:
    mov bx, es
    mov ax, @data
    mov ds, ax
    mov es, bx

    mov ah, 09h
    lea dx, msg_run
    int 21h

    mov cl, es:[80h]
    xor ch, ch
    cmp cx, 0
    jne has_param

    mov ah, 09h
    lea dx, msg_none
    int 21h
    jmp child_exit

has_param:
    mov ah, 09h
    lea dx, msg_par
    int 21h

    mov si, 81h
print_param:
    mov dl, es:[si]
    mov ah, 02h
    int 21h
    inc si
    loop print_param

    mov ah, 09h
    lea dx, msg_nl
    int 21h

child_exit:
    mov ax, 4C00h
    int 21h

end start