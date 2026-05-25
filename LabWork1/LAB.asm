; Опис сегмента стека
STSEG SEGMENT PARA STACK "STACK"
          DB 64 DUP("STACK")
STSEG ENDS
; Опис сегмента даних
DSEG SEGMENT PARA PUBLIC "DATA"
    SOURCE DB 10, 20, 30, 40
    DEST   DB 4 DUP("?")
DSEG ENDS
; Опис сегмента коду
CSEG SEGMENT PARA PUBLIC "CODE"
; код основної процедури
MAIN PROC FAR
         ASSUME CS:CSEG, DS:DSEG, SS:STSEG
         ; адреса повернення
         PUSH   DS
         MOV    AX, 0
         PUSH   AX
         ; ініціалізація сегмента даних
         MOV    AX, DSEG
         MOV    DS, AX
         ; обнулення масиву DEST
         MOV    DEST, 0
         MOV    DEST+1, 0
         MOV    DEST+2, 0
         MOV    DEST+3, 0
         ; пересилання даних з масиву SOURCE до масиву DEST у зворотному порядку
         MOV    AL, SOURCE
         MOV    DEST+3, AL
         MOV    AL,SOURCE+1
         MOV    DEST+2, AL
         MOV    AL,SOURCE+2
         MOV    DEST+1, AL
         MOV    AL,SOURCE+3
         MOV    DEST, AL
         RET
MAIN ENDP
CSEG ENDS
END MAIN