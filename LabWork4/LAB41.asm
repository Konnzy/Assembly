STSEG SEGMENT PARA STACK 'STACK'
              DB 64 DUP('STACK')
STSEG ENDS

DSEG SEGMENT PARA PUBLIC 'DATA'
        ENTERSTR          DB 13,10,"Enter array max length (1-100): $"
        ENTER_ELEMENTS    DB 13,10,"Enter elements([-327]-[327]):",13,10,"$"

        ELEM_PREFIX       DB "A[", "$"
        ELEM_MID          DB "] = ", "$"

        RESULT_HEADER     DB 13,10,"--- RESULTS ---",13,10,"$"

        ARRAY_MSG         DB 13,10,"Array: $"
        SUM_MSG           DB 13,10,"Sum = $"
        MAX_MSG           DB 13,10,"Max = $"
        SORTED_MSG        DB 13,10,"Sorted array: $"

        SPACE             DB " $"
        NEWLINE           DB 13,10,"$"

        EXIT_STRING       DB 13,10,"Do you want to continue? (Y/N): $"
        EXIT_WRONG_ANSWER DB 13,10,"Your answer is not Y or N. Please try again.$"

        INVALID_INPUT     DB 13,10,"Invalid input. Please enter a number between -327 and 327.$"
        EMPTY_INPUT       DB 13,10,"Input cannot be empty. Please enter a number.$"
        OVERFLOW_ERROR    DB 13,10,"Overflow error. Please enter a number between -327 and 327.$"
        RANGE_ERROR       DB 13,10,"Number out of range. Please enter a number between 1 and 100.$"

        MAX_LENGTH        DW ?

        ARRAY             DW 100 DUP(?)

        RESULT            DW ?
        MAX_VALUE         DW ?
        VALUE             DW ?

        INPUT_BUFFER      DB 7
                          DB ?
                          DB 7 DUP(?)
DSEG ENDS

CSEG SEGMENT PARA PUBLIC 'CODE'
                                    ASSUME CS:CSEG, DS:DSEG, SS:STSEG

MAIN PROC FAR
                                    MOV    AX, DSEG
                                    MOV    DS, AX

        MAIN_LOOP:
                                    CALL   INPUT_PARAMETERS
                                    CALL   INPUT_ARRAY
                                    CALL   PROCESS_ARRAY
                                    CALL   PRINT_RESULT

        ASK_EXIT:
                                    LEA    DX, EXIT_STRING
                                    MOV    AH, 09H
                                    INT    21H

                                    MOV    AH, 01H
                                    INT    21H

                                    CMP    AL, 'Y'
                                    JE     MAIN_LOOP
                                    CMP    AL, 'N'
                                    JE     EXIT_PROGRAM

                                    LEA    DX, EXIT_WRONG_ANSWER
                                    MOV    AH, 09H
                                    INT    21H
                                    JMP    ASK_EXIT

        EXIT_PROGRAM:
                                    MOV    AH, 4CH
                                    INT    21H
MAIN ENDP

INPUT_PARAMETERS PROC
        IML_LOOP:
                                    LEA    DX, ENTERSTR
                                    MOV    AH, 09h
                                    INT    21h

                                    ; Зчитування введення у буфер
                                    MOV    AH, 0Ah
                                    LEA    DX, INPUT_BUFFER
                                    INT    21h

                                    ; Перевірка введеного числа
                                    CALL   VALIDATE_INPUT
                                    CMP    AL, 1
                                    JE     IML_LOOP

                                    MOV    AX, VALUE
                                    CMP    AX, 1
                                    JL     IML_BAD
                                    CMP    AX, 100
                                    JG     IML_BAD

                                    ; Збереження коректного розміру масиву
                                    MOV    MAX_LENGTH, AX
                                    RET

        IML_BAD:
                                    LEA    DX, RANGE_ERROR
                                    MOV    AH, 09h
                                    INT    21h
                                    JMP    IML_LOOP
INPUT_PARAMETERS ENDP

INPUT_ARRAY PROC
                                    LEA    DX, ENTER_ELEMENTS
                                    MOV    AH, 09h
                                    INT    21h

                                    MOV    CX, MAX_LENGTH
                                    XOR    SI, SI

        MANUAL_LOOP:
                                    ; Перехід на новий рядок перед введенням елемента
                                    LEA    DX, NEWLINE
                                    MOV    AH, 09h
                                    INT    21h

        PRINT_CURRENT_ELEMENT:
                                    LEA    DX, ELEM_PREFIX
                                    MOV    AH, 09h
                                    INT    21h

                                    ; Перетворення зміщення SI у індекс елемента
                                    MOV    AX, SI
                                    SHR    AX, 1
                                    CALL   PRINT_NUMBER

                                    LEA    DX, ELEM_MID
                                    MOV    AH, 09h
                                    INT    21h

                                    PUSH   CX
                                    PUSH   SI

                                    MOV    AH, 0Ah
                                    LEA    DX, INPUT_BUFFER
                                    INT    21h

                                    CALL   VALIDATE_INPUT

                                    POP    SI
                                    POP    CX

                                    CMP    AL, 1
                                    JE     INVALID_ELEMENT_RETRY

                                    ; Перевірка допустимих меж елемента масиву: -327..327
                                    MOV    AX, VALUE
                                    CMP    AX, -327
                                    JL     ELEMENT_RANGE_ERROR
                                    CMP    AX, 327
                                    JG     ELEMENT_RANGE_ERROR

                                    ; Запис коректного значення в масив
                                    MOV    ARRAY[SI], AX

                                    ADD    SI, 2
                                    LOOP   MANUAL_LOOP
                                    RET

        ELEMENT_RANGE_ERROR:
                                    LEA    DX, INVALID_INPUT
                                    MOV    AH, 09h
                                    INT    21h

        INVALID_ELEMENT_RETRY:
                                    LEA    DX, NEWLINE
                                    MOV    AH, 09h
                                    INT    21h
                                    JMP    PRINT_CURRENT_ELEMENT
INPUT_ARRAY ENDP

PROCESS_ARRAY PROC
                                    ; Початкова ініціалізація суми та максимуму
                                    MOV    AX, ARRAY[0]
                                    MOV    RESULT, 0
                                    MOV    MAX_VALUE, AX

                                    MOV    CX, MAX_LENGTH
                                    XOR    SI, SI

        PROC_LOOP:
                                    MOV    AX, ARRAY[SI]

                                    ADD    RESULT, AX

                                    CMP    AX, MAX_VALUE
                                    JLE    NEXT_EL
                                    MOV    MAX_VALUE, AX

        NEXT_EL:
                                    ADD    SI, 2
                                    LOOP   PROC_LOOP

                                    RET
PROCESS_ARRAY ENDP

SORT_ARRAY PROC
                                    MOV    CX, MAX_LENGTH
                                    DEC    CX

        OUTER:
                                    PUSH   CX
                                    XOR    SI, SI
                                    MOV    CX, MAX_LENGTH
                                    DEC    CX

        INNER:
                                    MOV    AX, ARRAY[SI]
                                    CMP    AX, ARRAY[SI+2]
                                    JLE    NO_SWAP

                                    XCHG   AX, ARRAY[SI+2]
                                    MOV    ARRAY[SI], AX

        NO_SWAP:
                                    ADD    SI, 2
                                    LOOP   INNER

                                    POP    CX
                                    LOOP   OUTER
                                    RET
SORT_ARRAY ENDP

VALIDATE_INPUT PROC
                                    MOV    AL, [INPUT_BUFFER+1]
                                    CMP    AL, 0
                                    JE     EMPTY_INPUT_LABEL

                                    LEA    SI, [INPUT_BUFFER+2]
                                    XOR    CX, CX
                                    MOV    CL, [INPUT_BUFFER+1]

                                    XOR    AX, AX
                                    XOR    DI, DI

                                    MOV    BL, [SI]
                                    CMP    BL, '-'
                                    JNE    CHECK_FIRST_DIGIT

                                    CMP    CL, 1
                                    JE     INVALID_INPUT_LABEL
                                    MOV    DI, 1
                                    INC    SI
                                    DEC    CX

        CHECK_FIRST_DIGIT:
                                    CMP    CX, 0
                                    JE     INVALID_INPUT_LABEL

        VALIDATE_LOOP:
                                    MOV    BL, [SI]
                                    CMP    BL, '0'
                                    JB     INVALID_INPUT_LABEL
                                    CMP    BL, '9'
                                    JA     INVALID_INPUT_LABEL

                                    MOV    BX, 10
                                    IMUL   BX
                                    JO     RANGE_ERROR_LABEL_VALIDATE

                                    MOV    BL, [SI]
                                    SUB    BL, '0'
                                    XOR    BH, BH
                                    ADD    AX, BX
                                    JO     RANGE_ERROR_LABEL_VALIDATE

                                    INC    SI
                                    LOOP   VALIDATE_LOOP

                                    CMP    DI, 1
                                    JNE    STORE_VALUE

                                    NEG    AX
                                    JO     RANGE_ERROR_LABEL_VALIDATE

        STORE_VALUE:
                                    MOV    VALUE, AX
                                    XOR    AL, AL
                                    RET

        EMPTY_INPUT_LABEL:
                                    LEA    DX, EMPTY_INPUT
                                    MOV    AH, 09H
                                    INT    21H
                                    MOV    AL, 1
                                    RET

        INVALID_INPUT_LABEL:
                                    LEA    DX, INVALID_INPUT
                                    MOV    AH, 09H
                                    INT    21H
                                    MOV    AL, 1
                                    RET

        RANGE_ERROR_LABEL_VALIDATE:
                                    LEA    DX, OVERFLOW_ERROR
                                    MOV    AH, 09H
                                    INT    21H
                                    MOV    AL, 1
                                    RET
VALIDATE_INPUT ENDP

PRINT_NUMBER PROC
                                    PUSH   AX
                                    PUSH   BX
                                    PUSH   CX
                                    PUSH   DX

                                    TEST   AX, AX
                                    JNS    PN_POSITIVE

                                    ; Зберігаємо AX, бо MOV AH, 02H змінює AX
                                    PUSH   AX

                                    MOV    DL, '-'
                                    MOV    AH, 02H
                                    INT    21H

                                    POP    AX
                                    NEG    AX

        PN_POSITIVE:
                                    XOR    CX, CX
                                    MOV    BX, 10

        PN_LOOP:
                                    XOR    DX, DX
                                    DIV    BX
                                    PUSH   DX
                                    INC    CX
                                    TEST   AX, AX
                                    JNZ    PN_LOOP

        PN_PRINT:
                                    POP    DX
                                    ADD    DL, '0'
                                    MOV    AH, 02H
                                    INT    21H
                                    LOOP   PN_PRINT

                                    POP    DX
                                    POP    CX
                                    POP    BX
                                    POP    AX
                                    RET
PRINT_NUMBER ENDP

PRINT_ARRAY PROC
                                    ; Збереження регістрів перед виведенням масиву
                                    PUSH   CX
                                    PUSH   SI

                                    MOV    CX, MAX_LENGTH
                                    XOR    SI, SI

        PA_LOOP:
                                    ; Виведення поточного елемента масиву
                                    MOV    AX, ARRAY[SI]
                                    CALL   PRINT_NUMBER

                                    MOV    DL, ' '
                                    MOV    AH, 02h
                                    INT    21h

                                    ADD    SI, 2
                                    LOOP   PA_LOOP

                                    LEA    DX, NEWLINE
                                    MOV    AH, 09h
                                    INT    21h

                                    POP    SI
                                    POP    CX
                                    RET
PRINT_ARRAY ENDP

PRINT_RESULT PROC
                                    LEA    DX, RESULT_HEADER
                                    MOV    AH, 09h
                                    INT    21h

                                    LEA    DX, ARRAY_MSG
                                    MOV    AH, 09h
                                    INT    21h
                                    CALL   PRINT_ARRAY

                                    LEA    DX, SUM_MSG
                                    MOV    AH, 09h
                                    INT    21h
                                    MOV    AX, RESULT
                                    CALL   PRINT_NUMBER

                                    LEA    DX, NEWLINE
                                    MOV    AH, 09h
                                    INT    21h

                                    LEA    DX, MAX_MSG
                                    MOV    AH, 09h
                                    INT    21h
                                    MOV    AX, MAX_VALUE
                                    CALL   PRINT_NUMBER

                                    LEA    DX, NEWLINE
                                    MOV    AH, 09h
                                    INT    21h

                                    CALL   SORT_ARRAY

                                    LEA    DX, SORTED_MSG
                                    MOV    AH, 09h
                                    INT    21h
                                    CALL   PRINT_ARRAY

                                    RET
PRINT_RESULT ENDP

CSEG ENDS
END MAIN