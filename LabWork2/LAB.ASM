STSEG SEGMENT PARA STACK 'STACK'
              DB 64 DUP('STACK')
STSEG ENDS

DSEG SEGMENT PARA PUBLIC 'DATA'
        WELCOME_STRING    DB "Welcome to the multiplication by 3 program! $"
        ENTERSTR          DB 13,10,"Enter a number(-10922 to 10922): $"
        RESULT_STRING     DB 13,10,"The result is: $"
        EXIT_STRING       DB 13,10,"Do you want to continue? (Y/N): $"
        EXIT_WRONG_ANSWER DB 13,10,"Your answer is not Y or N. Please try again. $"
        INVALID_INPUT     DB 13,10,"Invalid input. Please enter a number between -10922 and 10922. $"
        EMPTY_INPUT       DB 13,10,"Input cannot be empty. Please enter a number. $"
        OVERFLOW_ERROR    DB 13,10,"Overflow error. Please enter a number between -10922 and 10922. $"

        VALUE             DW ?
        RESULT            DW ?

        INPUT_BUFFER      DB 7
                          DB ?
                          DB 7 DUP(?)
DSEG ENDS

CSEG SEGMENT PARA PUBLIC 'CODE'
                             ASSUME CS:CSEG, DS:DSEG, SS:STSEG

MAIN PROC FAR
                             MOV    AX, DSEG
                             MOV    DS, AX

                             LEA    DX, WELCOME_STRING
                             MOV    AH, 09H
                             INT    21H

        MAIN_LOOP:
                             LEA    DX, ENTERSTR
                             MOV    AH, 09H
                             INT    21H

                             MOV    AH, 0AH
                             LEA    DX, INPUT_BUFFER
                             INT    21H

                             CALL   TRANSFORM_TO_NUMERIC
                             CALL   MULTIPLY_BY_3
                             CMP    AL, 1
                             JE     MAIN_LOOP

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

TRANSFORM_TO_NUMERIC PROC
                             LEA    SI, [INPUT_BUFFER+2]

                             XOR    CX, CX
                             MOV    CL, [INPUT_BUFFER+1]

                             XOR    AX, AX
                             XOR    DI, DI

                             MOV    DL, [SI]
                             CMP    DL, '-'
                             JNE    CONVERT_LOOP_START

                             MOV    DI, 1
                             INC    SI
                             DEC    CX

        CONVERT_LOOP_START:
                             CMP    CX, 0
                             JE     STORE_ZERO

        CONVERT_LOOP:
                             MOV    BX, 10
                             IMUL   BX

                             MOV    DL, [SI]
                             SUB    DL, '0'
                             XOR    DH, DH
                             ADD    AX, DX

                             INC    SI
                             LOOP   CONVERT_LOOP

                             CMP    DI, 1
                             JNE    STORE_VALUE
                             NEG    AX

        STORE_VALUE:
                             MOV    VALUE, AX
                             RET

        STORE_ZERO:
                             MOV    VALUE, 0
                             RET
TRANSFORM_TO_NUMERIC ENDP

MULTIPLY_BY_3 PROC
                             MOV    AL, [INPUT_BUFFER+1]
                             CMP    AL, 0
                             JE     EMPTY_INPUT_LABEL

                             LEA    SI, [INPUT_BUFFER+2]
                             XOR    CX, CX
                             MOV    CL, [INPUT_BUFFER+1]

                             MOV    AL, [SI]
                             CMP    AL, '-'
                             JE     CHECK_MINUS

        CHECK_DIGITS:
        VALIDATE_LOOP:
                             MOV    AL, [SI]
                             CMP    AL, '0'
                             JB     INVALID_INPUT_LABEL
                             CMP    AL, '9'
                             JA     INVALID_INPUT_LABEL

                             INC    SI
                             LOOP   VALIDATE_LOOP
                             JMP    CHECK_RANGE

        CHECK_MINUS:
                             CMP    CL, 1
                             JE     INVALID_INPUT_LABEL

                             INC    SI
                             DEC    CX
                             JMP    CHECK_DIGITS

        CHECK_RANGE:
                             MOV    AX, VALUE
                             CMP    AX, -10922
                             JL     RANGE_ERROR_LABEL
                             CMP    AX, 10922
                             JG     RANGE_ERROR_LABEL

                             MOV    BX, 3
                             IMUL   BX
                             JO     RANGE_ERROR_LABEL

                             MOV    RESULT, AX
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

        RANGE_ERROR_LABEL:
                             LEA    DX, OVERFLOW_ERROR
                             MOV    AH, 09H
                             INT    21H
                             MOV    AL, 1
                             RET
MULTIPLY_BY_3 ENDP

PRINT_RESULT PROC
                             LEA    DX, RESULT_STRING
                             MOV    AH, 09H
                             INT    21H

                             MOV    BX, RESULT
                             OR     BX, BX
                             JNS    PN_POSITIVE

                             MOV    AL, '-'
                             INT    29H
                             NEG    BX

        PN_POSITIVE:
                             MOV    AX, BX
                             XOR    CX, CX
                             MOV    BX, 10

        PN_LOOP:
                             XOR    DX, DX
                             DIV    BX
                             ADD    DL, '0'
                             PUSH   DX
                             INC    CX
                             TEST   AX, AX
                             JNZ    PN_LOOP

        PN_PRINT:
                             POP    AX
                             INT    29H
                             LOOP   PN_PRINT
                             RET
PRINT_RESULT ENDP

CSEG ENDS
END MAIN