; baseconv.asm — Usage: ./baseconv <from_base> <to_base> <number>
BITS 64

section .data
    DIGITS db "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    err_msg db "Error: Invalid input or overflow or smth else idk", 10
    err_len equ $ - err_msg
    nl db 10

section .bss
    outbuf resb 80

section .text
    global _start

_start:
    ;Check argc
    mov rax, [rsp]
    cmp rax, 4
    jne .error_exit

    ;Parse <from_base>
    mov rdi, [rsp + 16]
    call str_to_int ; This is where rax becomes from_base
    cmp rax, 2
    jl .error_exit
    cmp rax, 36
    jg .error_exit
    mov rbx, rax ; RBX = from_base 

    ;Parse <to_base>
    mov rdi, [rsp + 24]
    call str_to_int
    cmp rax, 2
    jl .error_exit
    cmp rax, 36
    jg .error_exit
    mov rbp, rax ; RBP = to_base

    ;Convert <number> string to Integer
    mov rsi, [rsp + 32] ; RSI = <number>
    xor r12, r12 ; R12 = total used later
.parse_num:
    ; Check if we done parsing the number and jmp to next if so
    movzx rax, byte [rsi]
    test al, al
    jz .convert_init
    
    ; Normalize lowercase to uppercase err if greater than Z
    cmp al, 'a'
    jl .find_digit
    cmp al, 'z'
    jg .error_exit
    sub al, 32 ; Upper case to lower case conversion

.find_digit:
    xor rcx, rcx ; this will be our incrementor thingy as the index for the array we have
.find_idx:
    cmp rcx, 36             ; Ran out of digits to check
    je .error_exit

    cmp al, [DIGITS + rcx] ; so from before al (last 8 of rax) holds the character and we compare it 
    je .check_base

    inc rcx
    jmp .find_idx

; method to go from base n to 10 is have a running total, multiply it by the base then add the digit 

.check_base:
    cmp rcx, rbx ; Is digit >= from_base? (e.g., '9' in base 8) remeber we put rbx to be from_base rbp to to_base
    jae .error_exit

    ; Multiply: R12 = R12 * RBX also check for overflow so do so safely very cool
    mov rax, r12
    mul rbx ; RDX:RAX = RAX * RBX
    test rdx, rdx ; If RDX != 0, result > 64 bits overflow error 
    jnz .error_exit
    
    add rax, rcx ; Add new digit
    jo .error_exit ; Jump if overflow flag set
    mov r12, rax ; Stores the running total/Accumulator 

    ;go next
    inc rsi
    jmp .parse_num

.convert_init:
    lea rdi, [outbuf + 78]  ; Pointer to end of buffer cuz base conv div goes from lowest to highest
    mov rax, r12 ; final answer in rax
    
    ; Handle zero case explicitly
    test rax, rax
    jnz .convert_loop
    ; if 0 we just put the str 0 into end of buffer and go to printing
    mov byte [rdi], '0'
    dec rdi
    jmp .print_res

.convert_loop:
    xor rdx, rdx
    div rbp ; RAX = quot, RDX = rem (we need this)

    movzx rcx, byte [DIGITS + rdx] ; make sure we put it in letter if >9
    mov [rdi], cl ; put it into buffer (cl is last 8 of rcx)
    dec rdi ; go one byte less for buffer

    test rax, rax ; rax(quot) if 0 then we done
    jnz .convert_loop

.print_res:
    inc rdi ; RDI was pointing to nothing since last thing we did was dec it 
    mov rsi, rdi ; mem address of string goes to rsi for printing
    lea rdx, [outbuf + 79] ; end of buffer
    sub rdx, rsi ; total lenght of string we printing end-len
    mov rax, 1 ;write
    mov rdi, 1 ;stdout
    syscall

    ; \n
    mov rax, 1
    mov rdi, 1
    lea rsi, [nl]
    mov rdx, 1
    syscall

    jmp .exit_success

.error_exit:
    ; print error
    mov rax, 1
    mov rdi, 2 ; stderr
    lea rsi, [err_msg]
    mov rdx, err_len
    syscall
    
    mov rdi, 1 ; Return error code 1
    jmp .do_exit

.exit_success:
    xor rdi, rdi ; Return 0

.do_exit:
    mov rax, 60
    syscall

; Helper: String to Int (for bases)
str_to_int:
    xor rax, rax ; zeros it
.loop:
    ; when calling rdi will hold address of string
    ; we just want a byte as we loop thro for all the bytes
    movzx rcx, byte [rdi] ; movzx zeros leading  so we grab 1 byte and put into rcx

    test cl, cl ; see if its null term and if so we done keep original
    jz .done
    cmp cl, '0'
    jl .err
    cmp cl, '9'
    jg .err

    sub rcx, '0' ; turn to number cuz 0 = 48 and 1 is 49 etc
    ; for n>0 digit numbers
    imul rax, 10 ;first loop rax is just 0 so does nothing but next loop mul by 10 then add rcx which would be current number
    ; ex on first loop we add 1 to rax (line below) then mul by 10 so its 10 then we add 6 (current rcx) so it becomes 16 and then we done
    add rax, rcx 

    inc rdi ; add 1 to addy so go next byte
    jmp .loop
.err:
    mov rax, 0 ; Return 0 (invalid base)
.done: ; yipee we done
    ret