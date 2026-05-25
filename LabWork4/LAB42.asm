STSEG SEGMENT PARA STACK 'STACK'
              DB 64 DUP('STACK')
STSEG ENDS

DSEG SEGMENT PARA PUBLIC 'DATA'
        ROWS_MSG          DB 13,10,"Enter number of rows (1-10): $"
        COLS_MSG          DB 13,10,"Enter number of columns (1-10): $"

        ENTER_ELEMENTS    DB 13,10,"Enter matrix elements (-32768-32767):",13,10,"$"
        SEARCH_MSG        DB 13,10,"Enter element to search (-32768-32767): $"

        ELEM_PREFIX       DB "A[", "$"
        ELEM_MID          DB "][", "$"
        ELEM_END          DB "] = ", "$"

        RESULT_HEADER     DB 13,10,"--- SEARCH RESULTS ---",13,10,"$"
        FOUND_MSG         DB 13,10,"Found at A[", "$"
        FOUND_MID         DB "][", "$"
        FOUND_END         DB "]", "$"
        NOT_FOUND_MSG     DB 13,10,"Element was not found in matrix.$"

        NEWLINE           DB 13,10,"$"

        EXIT_STRING       DB 13,10,"Do you want to continue? (Y/N): $"
        EXIT_WRONG_ANSWER DB 13,10,"Your answer is not Y or N. Please try again.$"

        INVALID_INPUT     DB 13,10,"Invalid input. Please enter a number between -32768 and 32767.$"
        EMPTY_INPUT       DB 13,10,"Input cannot be empty. Please enter a number.$"
        OVERFLOW_ERROR    DB 13,10,"Overflow error. Please enter a number between -32768 and 32767.$"
        RANGE_ERROR       DB 13,10,"Number out of range. Please enter a number between 1 and 10.$"

        ROWS              DW ?
        COLS              DW ?
        ROW_INDEX         DW ?
        COL_INDEX         DW ?
        SEARCH_VALUE      DW ?
        VALUE             DW ?
        FOUND_FLAG        DB ?

        MATRIX            DW 100 DUP(?)

        INPUT_BUFFER      DB 8
                          DB ?
                          DB 8 DUP(?)
DSEG ENDS

CSEG SEGMENT PARA PUBLIC 'CODE'
                                      ASSUME CS:CSEG, DS:DSEG, SS:STSEG

MAIN PROC FAR
                                      MOV    AX, DSEG
                                      MOV    DS, AX

        MAIN_LOOP:
                                      CALL   INPUT_MATRIX_SIZE
                                      CALL   INPUT_MATRIX
                                      CALL   INPUT_SEARCH_VALUE
                                      CALL   FIND_ELEMENT_COORDS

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

INPUT_MATRIX_SIZE PROC

        INPUT_ROWS:
                                      LEA    DX, ROWS_MSG
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AH, 0AH
                                      LEA    DX, INPUT_BUFFER
                                      INT    21H

                                      CALL   VALIDATE_INPUT
                                      CMP    AL, 1
                                      JE     INPUT_ROWS

                                      MOV    AX, VALUE
                                      CMP    AX, 1
                                      JL     BAD_ROWS
                                      CMP    AX, 10
                                      JG     BAD_ROWS

                                      MOV    ROWS, AX
                                      JMP    INPUT_COLS

        BAD_ROWS:
                                      LEA    DX, RANGE_ERROR
                                      MOV    AH, 09H
                                      INT    21H
                                      JMP    INPUT_ROWS

        INPUT_COLS:
                                      LEA    DX, COLS_MSG
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AH, 0AH
                                      LEA    DX, INPUT_BUFFER
                                      INT    21H

                                      CALL   VALIDATE_INPUT
                                      CMP    AL, 1
                                      JE     INPUT_COLS

                                      MOV    AX, VALUE
                                      CMP    AX, 1
                                      JL     BAD_COLS
                                      CMP    AX, 10
                                      JG     BAD_COLS

                                      ; Збереження кількості стовпців
                                      MOV    COLS, AX
                                      RET

        BAD_COLS:
                                      LEA    DX, RANGE_ERROR
                                      MOV    AH, 09H
                                      INT    21H
                                      JMP    INPUT_COLS

INPUT_MATRIX_SIZE ENDP

INPUT_MATRIX PROC
                                      LEA    DX, ENTER_ELEMENTS
                                      MOV    AH, 09H
                                      INT    21H

                                      ; Початок введення з першого рядка
                                      MOV    ROW_INDEX, 0

        ROW_LOOP_INPUT:
                                      ; Перевірка, чи всі рядки вже введені
                                      MOV    AX, ROW_INDEX
                                      CMP    AX, ROWS
                                      JGE    INPUT_MATRIX_DONE

                                      ; Початок обробки рядка з першого стовпця
                                      MOV    COL_INDEX, 0

        COL_LOOP_INPUT:
                                      ; Перевірка, чи всі стовпці поточного рядка введені
                                      MOV    AX, COL_INDEX
                                      CMP    AX, COLS
                                      JGE    NEXT_INPUT_ROW

                                      LEA    DX, NEWLINE
                                      MOV    AH, 09H
                                      INT    21H

        PRINT_CURRENT_MATRIX_ELEMENT:
                                      ; Виведення початку позначення елемента A[
                                      LEA    DX, ELEM_PREFIX
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AX, ROW_INDEX
                                      CALL   PRINT_NUMBER

                                      LEA    DX, ELEM_MID
                                      MOV    AH, 09H
                                      INT    21H

                                      ; Виведення індексу стовпця
                                      MOV    AX, COL_INDEX
                                      CALL   PRINT_NUMBER

                                      LEA    DX, ELEM_END
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AH, 0AH
                                      LEA    DX, INPUT_BUFFER
                                      INT    21H

                                      CALL   VALIDATE_INPUT
                                      CMP    AL, 1
                                      JE     RETRY_MATRIX_ELEMENT

                                      ; Обчислення зміщення елемента MATRIX[i][j]:
                                      ; SI = (ROW_INDEX * COLS + COL_INDEX) * 2
                                      MOV    AX, ROW_INDEX
                                      MOV    BX, COLS
                                      MUL    BX
                                      ADD    AX, COL_INDEX
                                      SHL    AX, 1
                                      MOV    SI, AX

                                      MOV    AX, VALUE
                                      MOV    MATRIX[SI], AX

                                      INC    COL_INDEX
                                      JMP    COL_LOOP_INPUT

        RETRY_MATRIX_ELEMENT:
                                      LEA    DX, NEWLINE
                                      MOV    AH, 09H
                                      INT    21H
                                      JMP    PRINT_CURRENT_MATRIX_ELEMENT

        NEXT_INPUT_ROW:
                                      INC    ROW_INDEX
                                      JMP    ROW_LOOP_INPUT

        INPUT_MATRIX_DONE:
                                      RET

INPUT_MATRIX ENDP

INPUT_SEARCH_VALUE PROC

        SEARCH_INPUT_LOOP:
                                      LEA    DX, SEARCH_MSG
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AH, 0AH
                                      LEA    DX, INPUT_BUFFER
                                      INT    21H

                                      CALL   VALIDATE_INPUT
                                      CMP    AL, 1
                                      JE     SEARCH_INPUT_LOOP

                                      MOV    AX, VALUE
                                      MOV    SEARCH_VALUE, AX
                                      RET

INPUT_SEARCH_VALUE ENDP

FIND_ELEMENT_COORDS PROC
                                      LEA    DX, RESULT_HEADER
                                      MOV    AH, 09H
                                      INT    21H

                                      ; Скидання прапорця знаходження та початок пошуку з першого рядка
                                      MOV    FOUND_FLAG, 0
                                      MOV    ROW_INDEX, 0

        ROW_LOOP_SEARCH:
                                      ; Перевірка завершення проходу по рядках
                                      MOV    AX, ROW_INDEX
                                      CMP    AX, ROWS
                                      JGE    SEARCH_DONE

                                      MOV    COL_INDEX, 0

        COL_LOOP_SEARCH:
                                      ; Перевірка завершення проходу по стовпцях
                                      MOV    AX, COL_INDEX
                                      CMP    AX, COLS
                                      JGE    NEXT_SEARCH_ROW

                                      ; SI = (ROW_INDEX * COLS + COL_INDEX) * 2
                                      MOV    AX, ROW_INDEX
                                      MOV    BX, COLS
                                      MUL    BX
                                      ADD    AX, COL_INDEX
                                      SHL    AX, 1
                                      MOV    SI, AX

                                      MOV    AX, MATRIX[SI]
                                      CMP    AX, SEARCH_VALUE
                                      JNE    NOT_MATCH

                                      ; Позначення, що елемент знайдено хоча б один раз
                                      MOV    FOUND_FLAG, 1

                                      LEA    DX, FOUND_MSG
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AX, ROW_INDEX
                                      CALL   PRINT_NUMBER

                                      LEA    DX, FOUND_MID
                                      MOV    AH, 09H
                                      INT    21H

                                      MOV    AX, COL_INDEX
                                      CALL   PRINT_NUMBER

                                      LEA    DX, FOUND_END
                                      MOV    AH, 09H
                                      INT    21H

        NOT_MATCH:
                                      INC    COL_INDEX
                                      JMP    COL_LOOP_SEARCH

        NEXT_SEARCH_ROW:
                                      INC    ROW_INDEX
                                      JMP    ROW_LOOP_SEARCH

        SEARCH_DONE:
                                      CMP    FOUND_FLAG, 1
                                      JE     SEARCH_EXIT

                                      LEA    DX, NOT_FOUND_MSG
                                      MOV    AH, 09H
                                      INT    21H

        SEARCH_EXIT:
                                      RET

FIND_ELEMENT_COORDS ENDP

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

CSEG ENDS
END MAIN