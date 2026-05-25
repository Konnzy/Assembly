PRINT_STR MACRO MSG
                  LEA DX, MSG
                  MOV AH, 09H
                  INT 21H
ENDM

READ_BUFFER MACRO BUFFER
                    MOV AH, 0AH
                    LEA DX, BUFFER
                    INT 21H
ENDM

PRINT_CHAR MACRO CHAR
                   MOV DL, CHAR
                   MOV AH, 02H
                   INT 21H
ENDM

CHECK_OVERFLOW MACRO ERROR_LABEL
                       JO ERROR_LABEL
ENDM

STSEG SEGMENT PARA STACK 'STACK'
              DB 64 DUP('STACK')
STSEG ENDS

DSEG SEGMENT PARA PUBLIC 'DATA'
        ENTERSTR          DB 13,10,"Enter a number for X(-30 to 32767): $"
        RESULT_STRING     DB 13,10,"Z = $"
        EXIT_STRING       DB 13,10,"Do you want to continue? (Y/N): $"
        EXIT_WRONG_ANSWER DB 13,10,"Your answer is not Y or N. Please try again. $"
        INVALID_INPUT     DB 13,10,"Invalid input. Please enter a number between -30 and 32767. $"
        EMPTY_INPUT       DB 13,10,"Input cannot be empty. Please enter a number. $"
        OVERFLOW_ERROR    DB 13,10,"Overflow error. Please enter a number between -30 and 32767. $"
        DIVISION_BY_ZERO  DB 13,10,"Division by zero error. Please enter a number between -30 and 32767. $"

        Z_FUNC_TITLE      DB 9, 9, '   _____  ,-', 13, 10
                          DB 9, 9, '  /__  /  | (36x^2 - 17x + 1) / x   if 0 < x <= 6', 13, 10
                          DB 9, 9, '    / / --< 35x^2 - 2x + 1          if x <= 0', 13, 10
                          DB 9, 9, '   / /__  | 1250 / x                if x > 6', 13, 10
                          DB 9, 9, '  /____/  `-', 13, 10
                          DB '$'

        RESULT            DW ?
        REMAINDER         DW ?
        DIVISOR_SAVE      DW ?
        IS_DIVISION       DB ?
        VALUE             DW ?

        INPUT_BUFFER      DB 7
                          DB ?
                          DB 7 DUP(?)
DSEG ENDS

CSEG SEGMENT PARA PUBLIC 'CODE'
                                    ASSUME         CS:CSEG, DS:DSEG, SS:STSEG

MAIN PROC FAR
                                    MOV            AX, DSEG
                                    MOV            DS, AX

                                    PRINT_STR      Z_FUNC_TITLE

        MAIN_LOOP:
                                    PRINT_STR      ENTERSTR

                                    READ_BUFFER    INPUT_BUFFER

                                    CALL           VALIDATE_INPUT
                                    CMP            AL, 1
                                    JE             MAIN_LOOP

                                    CALL           CALCULATE_Z
                                    CMP            AL, 1
                                    JE             MAIN_LOOP

                                    CALL           PRINT_RESULT

        ASK_EXIT:
                                    PRINT_STR      EXIT_STRING

                                    MOV            AH, 01H
                                    INT            21H

                                    CMP            AL, 'Y'
                                    JE             MAIN_LOOP
                                    CMP            AL, 'N'
                                    JE             EXIT_PROGRAM

                                    PRINT_STR      EXIT_WRONG_ANSWER
                                    JMP            ASK_EXIT

        EXIT_PROGRAM:
                                    MOV            AH, 4CH
                                    INT            21H
MAIN ENDP

VALIDATE_INPUT PROC
                                    MOV            AL, [INPUT_BUFFER+1]
                                    CMP            AL, 0
                                    JE             EMPTY_INPUT_LABEL

                                    LEA            SI, [INPUT_BUFFER+2]
                                    XOR            CX, CX
                                    MOV            CL, [INPUT_BUFFER+1]

                                    XOR            AX, AX
                                    XOR            DI, DI

                                    MOV            BL, [SI]
                                    CMP            BL, '-'
                                    JNE            CHECK_FIRST_DIGIT

                                    CMP            CL, 1
                                    JE             INVALID_INPUT_LABEL

                                    MOV            DI, 1
                                    INC            SI
                                    DEC            CX

        CHECK_FIRST_DIGIT:
                                    CMP            CX, 0
                                    JE             INVALID_INPUT_LABEL

        VALIDATE_LOOP:
                                    MOV            BL, [SI]
                                    CMP            BL, '0'
                                    JB             INVALID_INPUT_LABEL
                                    CMP            BL, '9'
                                    JA             INVALID_INPUT_LABEL

                                    MOV            BX, 10
                                    IMUL           BX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL_VALIDATE

                                    MOV            BL, [SI]
                                    SUB            BL, '0'
                                    XOR            BH, BH
                                    ADD            AX, BX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL_VALIDATE

                                    INC            SI
                                    LOOP           VALIDATE_LOOP

                                    CMP            DI, 1
                                    JNE            CHECK_RANGE

                                    NEG            AX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL_VALIDATE

        CHECK_RANGE:
                                    CMP            AX, -30
                                    JL             RANGE_ERROR_LABEL_VALIDATE
                                    CMP            AX, 32767
                                    JG             RANGE_ERROR_LABEL_VALIDATE

        STORE_VALUE:
                                    MOV            VALUE, AX
                                    XOR            AL, AL
                                    RET

        EMPTY_INPUT_LABEL:
                                    PRINT_STR      EMPTY_INPUT
                                    MOV            AL, 1
                                    RET

        INVALID_INPUT_LABEL:
                                    PRINT_STR      INVALID_INPUT
                                    MOV            AL, 1
                                    RET

        RANGE_ERROR_LABEL_VALIDATE:
                                    PRINT_STR      OVERFLOW_ERROR
                                    MOV            AL, 1
                                    RET
VALIDATE_INPUT ENDP

CALCULATE_Z PROC
                                    MOV            AX, VALUE
                                    MOV            IS_DIVISION, 0

                                    CMP            AX, 0
                                    JLE            CASE_2

                                    CMP            AX, 6
                                    JLE            CASE_1

                                    JMP            CASE_3

        CASE_1:
        ; Z = (36x^2 - 17x + 1) / x, if 0 < x <= 6

                                    MOV            BX, AX

                                    IMUL           AX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    MOV            CX, 36
                                    IMUL           CX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    MOV            SI, AX

                                    MOV            AX, BX
                                    MOV            CX, 17
                                    IMUL           CX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    SUB            SI, AX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    ADD            SI, 1
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    MOV            AX, SI
                                    CWD
                                    IDIV           BX

                                    MOV            RESULT, AX
                                    MOV            REMAINDER, DX
                                    MOV            DIVISOR_SAVE, BX
                                    MOV            IS_DIVISION, 1

                                    XOR            AL, AL
                                    RET

        CASE_2:
        ; Z = 35x^2 - 2x + 1, if x <= 0

                                    IMUL           AX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    MOV            CX, 35
                                    IMUL           CX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    MOV            SI, AX

                                    MOV            AX, VALUE
                                    ADD            AX, AX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    SUB            SI, AX
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    ADD            SI, 1
                                    CHECK_OVERFLOW RANGE_ERROR_LABEL

                                    MOV            RESULT, SI
                                    MOV            IS_DIVISION, 0

                                    XOR            AL, AL
                                    RET

        CASE_3:
        ; Z = 1250 / x, if x > 6

                                    MOV            BX, AX
                                    CMP            BX, 0
                                    JE             DIVISION_BY_ZERO_LABEL

                                    MOV            AX, 1250
                                    CWD
                                    IDIV           BX

                                    MOV            RESULT, AX
                                    MOV            REMAINDER, DX
                                    MOV            DIVISOR_SAVE, BX
                                    MOV            IS_DIVISION, 1

                                    XOR            AL, AL
                                    RET

        RANGE_ERROR_LABEL:
                                    PRINT_STR      OVERFLOW_ERROR
                                    MOV            AL, 1
                                    RET

        DIVISION_BY_ZERO_LABEL:
                                    PRINT_STR      DIVISION_BY_ZERO
                                    MOV            AL, 1
                                    RET
CALCULATE_Z ENDP

PRINT_NUMBER PROC
                                    PUSH           BX
                                    PUSH           CX
                                    PUSH           DX

                                    OR             AX, AX
                                    JNS            PN_POSITIVE

                                    PRINT_CHAR     '-'
                                    NEG            AX

        PN_POSITIVE:
                                    XOR            CX, CX
                                    MOV            BX, 10

        PN_LOOP:
                                    XOR            DX, DX
                                    DIV            BX
                                    PUSH           DX
                                    INC            CX
                                    TEST           AX, AX
                                    JNZ            PN_LOOP

        PN_PRINT:
                                    POP            DX
                                    ADD            DL, '0'
                                    MOV            AH, 02H
                                    INT            21H
                                    LOOP           PN_PRINT

                                    POP            DX
                                    POP            CX
                                    POP            BX
                                    RET
PRINT_NUMBER ENDP

PRINT_RESULT PROC
                                    PRINT_STR      RESULT_STRING

                                    MOV            AX, RESULT
                                    CALL           PRINT_NUMBER

                                    CMP            IS_DIVISION, 1
                                    JNE            PR_DONE

                                    MOV            AX, REMAINDER
                                    CMP            AX, 0
                                    JE             PR_DONE

                                    OR             AX, AX
                                    JNS            PR_REM_OK
                                    NEG            AX

        PR_REM_OK:
                                    PUSH           AX

                                    PRINT_CHAR     ' '

                                    POP            AX
                                    CALL           PRINT_NUMBER

                                    PRINT_CHAR     '/'

                                    MOV            AX, DIVISOR_SAVE
                                    OR             AX, AX
                                    JNS            PR_DIV_OK
                                    NEG            AX

        PR_DIV_OK:
                                    CALL           PRINT_NUMBER

        PR_DONE:
                                    RET
PRINT_RESULT ENDP

CSEG ENDS
END MAIN