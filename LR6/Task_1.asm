.model small
.stack 256

.data
    BUFFER_SIZE       equ 1024
    MAX_PATH_LEN      equ 126

    msg_start         db 'Program started: Counting lines in file', 0Dh, 0Ah, '$'
    msg_parsing       db 'Parsing command line arguments...', 0Dh, 0Ah, '$'
    msg_opening       db 'Opening specified file...', 0Dh, 0Ah, '$'
    msg_processing    db 'Reading file chunks and counting lines...', 0Dh, 0Ah, '$'
    msg_result        db 'Total lines count: $'
    msg_newline       db 0Dh, 0Ah, '$'
    msg_done          db 'Operation completed successfully', 0Dh, 0Ah, '$'

    err_no_args       db 'Error: File name not specified', 0Dh, 0Ah, '$'
    err_path_too_long db 'Error: File path exceeds maximum length', 0Dh, 0Ah, '$'
    err_file_open     db 'Error: Unable to open file (not found or path error)', 0Dh, 0Ah, '$'
    err_file_read     db 'Error: An error occurred while reading the file', 0Dh, 0Ah, '$'
    err_file_close    db 'Warning: Error closing file handle', 0Dh, 0Ah, '$'

    file_handle       dw 0
    filename_buf      db 128 dup(0)

    lines_low         dw 0
    lines_high        dw 0

    has_data          db 0
    last_char         db 0
    in_quotes         db 0

    file_buffer       db BUFFER_SIZE dup(?)

.code

print_str macro str_ptr
    mov ah, 09h
    lea dx, str_ptr
    int 21h
endm

start:
    mov bx, es
    mov ax, @data
    mov ds, ax

    print_str msg_start
    print_str msg_parsing

    mov es, bx
    mov si, 80h
    mov cl, es:[si]
    xor ch, ch
    cmp cx, 0
    jne parse_not_empty
    jmp no_arguments

parse_not_empty:
    inc si

skip_leading_spaces:
    mov al, es:[si]
    cmp al, ' '
    je  is_space_char
    cmp al, 09h
    je  is_space_char
    jmp check_first_char

is_space_char:
    inc si
    loop skip_leading_spaces
    jmp no_arguments

check_first_char:
    cmp al, 0Dh
    jne check_quote_start
    jmp no_arguments

check_quote_start:
    cmp al, '"'
    jne init_copy
    mov in_quotes, 1
    inc si
    dec cx
    jnz init_copy
    jmp no_arguments

init_copy:
    lea di, filename_buf
    mov dx, 0

copy_loop:
    mov al, es:[si]
    cmp al, 0Dh
    je  finish_copy

    cmp in_quotes, 1
    je  check_quote_end

    cmp al, ' '
    je  finish_copy
    cmp al, 09h
    je  finish_copy
    jmp do_store

check_quote_end:
    cmp al, '"'
    je  finish_copy

do_store:
    cmp dx, MAX_PATH_LEN
    jb  store_char
    jmp path_overflow

store_char:
    mov [di], al
    inc di
    inc si
    inc dx
    dec cx
    jnz copy_loop

finish_copy:
    cmp dx, 0
    jne store_zero_term
    jmp no_arguments

store_zero_term:
    mov byte ptr [di], 0

    print_str msg_opening

    mov ah, 3Dh
    mov al, 00h
    lea dx, filename_buf
    int 21h
    jnc open_success
    jmp error_open

open_success:
    mov file_handle, ax

    print_str msg_processing

read_chunk:
    mov ah, 3Fh
    mov bx, file_handle
    mov cx, BUFFER_SIZE
    lea dx, file_buffer
    int 21h
    jnc check_read_bytes
    jmp error_read

check_read_bytes:
    cmp ax, 0
    je  calc_eof_lines

    mov has_data, 1
    mov cx, ax
    lea si, file_buffer

scan_chunk:
    lodsb
    mov last_char, al

    cmp al, 0Ah
    jne skip_count

    add lines_low, 1
    adc lines_high, 0

skip_count:
    loop scan_chunk
    jmp read_chunk

calc_eof_lines:
    cmp has_data, 0
    je  do_close_file
    add lines_low, 1
    adc lines_high, 0

do_close_file:
    mov ah, 3Eh
    mov bx, file_handle
    int 21h
    jnc display_result
    print_str err_file_close

display_result:
    print_str msg_result

    mov dx, lines_high
    mov ax, lines_low
    call print_dword_dec

    print_str msg_newline
    print_str msg_done
    jmp exit_success

no_arguments:
    print_str err_no_args
    jmp exit_error

path_overflow:
    print_str err_path_too_long
    jmp exit_error

error_open:
    print_str err_file_open
    jmp exit_error

error_read:
    print_str err_file_read
    mov ah, 3Eh
    mov bx, file_handle
    int 21h
    jmp exit_error

exit_error:
    mov ax, 4C01h
    int 21h

exit_success:
    mov ax, 4C00h
    int 21h

print_dword_dec proc
    push ax
    push bx
    push cx
    push dx
    push si

    xor cx, cx
    mov bx, 10

div_loop:
    push ax
    mov ax, dx
    xor dx, dx
    div bx
    mov si, ax
    pop ax
    div bx

    push dx
    inc cx

    mov dx, si
    or  si, ax
    jnz div_loop

print_digits_loop:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop print_digits_loop

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_dword_dec endp

end start