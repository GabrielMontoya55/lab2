/*
* prelab2.asm
*
* Creado: 10/02/2026
* Autor : Diego Gabriel Montoya Wilhelm
* Descripción: Contador de segundos sincronizado con contador de botones
*/
/****************************************/
// Encabezado (Definición de Registros, Variables y Constantes)

.include "m328pdef.inc"

.def temp = r16
.def counter  = r17
.def overflows   = r18
.def te1 = r19
.def display = r20
.def contador = r21
.def ciclosde100ms = r22 

.org 0x0000
    rjmp START

table7seg: .DB 0x3F, 0x0A, 0x5D, 0x5B, 0x6A, 0x73, 0x77, 0x1A, 0x7F, 0x7A, 0x7E, 0x67, 0x35, 0x4F, 0x75, 0x74

START:
    ldi temp, 0x00
    STS UCSR0B, temp
    
    ; Inicializar stack pointer
    ldi temp, HIGH(RAMEND)
    out SPH, temp
    ldi temp, LOW(RAMEND)
    out SPL, temp

   ; Configurar Pines D9-D12 como salidas
    ldi temp, 0b00011110
    out DDRB, temp
    clr counter
    clr ciclosde100ms
    ldi temp, 0b01111111
    out DDRD, temp

    ; Configurar entradas para botones y salida para LED A3 (PC3)
    ldi temp, 0b00001000 ; bit 4 (A3) como salida para prender el led de alarma
    out DDRC, temp
    ldi temp, 0b00000011 ; pullups internos para los botones
    out PORTC, temp

    ; timer0
    ldi temp, (1<<CS02) | (1<<CS00)
    out TCCR0B, temp

main_loop:
    ; Mostrar el contador en los LEDs 
    mov temp, counter
    lsl temp            ; Desplazar a la izquierda para no usar el bit menos significativo
    out PORTB, temp

    ; comprobar botones
    sbis PINC, 1        ; Saltar si NO se presiona boton
    rcall sumac1
    sbis PINC, 0        ; Saltar si NO se presiona boton
    rcall restac1

    ; esperar 100ms x10
    rcall delay_100ms
    
    inc ciclosde100ms     ; Incrementar el contador para verificar que pase 1 sec
    cpi ciclosde100ms, 10 ; cuando termina de contar;
    brne comparar_valores; saltar a funcion que dicta uando se prende o apaga la alarma
    
    clr ciclosde100ms     ; volver a contar desde '
    inc counter         ; incrementar uno por uno el binario cada segundo
    andi counter, 0x0F  ; "mascara" para no sobrepasar el valor 15

comparar_valores:
    cp counter, contador ; comparar el binario en segundos con el binario del display
    brne fin_loop      ; si no son iguales, continuar
    
    ; Si son iguales:
    clr counter          ; reiniciar contador de segundos (leds)
    in temp, PORTC       ; Leer estado actual de PORTC
    ldi r23, (1<<PC3)    ; Cargar máscara del pin A3
    eor temp, r23        ; prender alarma
    out PORTC, temp 
	     
	fin_loop:
		rjmp main_loop
delay_100ms:
    ldi overflows, 6    ; aproximar 6 overflows del contador para simular 100ms (105ms)
espera_overflow:
    in temp, TIFR0      ; Leer banderas de interrupción del Timer0
    sbrs temp, TOV0     ; 
    rjmp espera_overflow       ; si no se activa la bandera espera hasta que se active
    
    ldi temp, (1<<TOV0) ; si llega aca limpia la bandera
    out TIFR0, temp
    
    dec overflows        ; restar un ciclo del overflow
    brne espera_overflow    ; Si no se han cumplido los 6 ciclos espera
    ret

sumac1:
    inc contador
    andi contador, 0x0F

    LDI ZH, HIGH(table7seg<<1)
    LDI ZL, LOW(table7seg<<1)
    add ZL, contador
    clr temp
    adc ZH, temp       
    LPM temp, Z
    OUT PORTD, temp

    rcall antiR ;antirrebota al presionar
espera_sumac1:  ; Esperar a soltar
    sbis PINC, 1    ;verificar si esta presionado 
    rjmp espera_sumac1  ; si el boton sigue presionado mantener el bucle
    ;cuando se suelta pasa linea
    rcall antiR ; Antirrebote al soltar
    ret

restac1:
    dec contador ; restar al contador
    andi contador, 0x0F

    LDI ZH, HIGH(table7seg<<1)
    LDI ZL, LOW(table7seg<<1)
    add ZL, contador
    clr temp
    adc ZH, temp
    LPM temp, Z
    OUT PORTD, temp

    rcall antiR ;
espera_restac1: ;esperar a soltar
    sbis PINC, 0
    rjmp espera_restac1
    rcall antiR
    ret

    ; Antirrebote 
antiR:
    ldi r30, 255
    ldi r31, 100
delay1: 
    dec r30
    brne delay1
    dec r31
    brne delay1
    ret