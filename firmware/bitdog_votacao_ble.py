"""Urna Bluetooth para BitDogLab v6.3 usando MicroPython.

O celular envia os candidatos e a vez do eleitor pela UART BLE. Na placa,
esquerda/direita escolhem, A confirma e B libera o proximo eleitor.
"""

import bluetooth
import struct
import time
from machine import ADC, I2C, PWM, Pin
from micropython import const
from neopixel import NeoPixel
from ssd1306 import SSD1306_I2C


_IRQ_CENTRAL_CONNECT = const(1)
_IRQ_CENTRAL_DISCONNECT = const(2)
_IRQ_GATTS_WRITE = const(3)
_IRQ_ENCRYPTION_UPDATE = const(28)

_FLAG_READ = const(0x0002)
_FLAG_WRITE = const(0x0008)
_FLAG_NOTIFY = const(0x0010)
_FLAG_READ_ENCRYPTED = const(0x0200)
_FLAG_WRITE_ENCRYPTED = const(0x1000)

_UART_SERVICE = bluetooth.UUID('6e400001-b5a3-f393-e0a9-e50e24dcca9e')
_UART_RX = bluetooth.UUID('6e400002-b5a3-f393-e0a9-e50e24dcca9e')
_UART_TX = bluetooth.UUID('6e400003-b5a3-f393-e0a9-e50e24dcca9e')
_UART = (
    _UART_SERVICE,
    (
        (_UART_RX, _FLAG_WRITE),
        (_UART_TX, _FLAG_READ | _FLAG_NOTIFY),
    ),
)

_DEVICE_INFO_SERVICE = bluetooth.UUID(0x180A)
_MODEL_NUMBER = bluetooth.UUID(0x2A24)
_MANUFACTURER_NAME = bluetooth.UUID(0x2A29)
_DEVICE_INFO = (
    _DEVICE_INFO_SERVICE,
    (
        (_MODEL_NUMBER, _FLAG_READ),
        (_MANUFACTURER_NAME, _FLAG_READ),
    ),
)

DEVICE_NAME = 'BitDogVote'
JOY_THRESHOLD = 11000
DEBOUNCE_MS = 240

MATRIX_MAP = (
    (24, 23, 22, 21, 20),
    (15, 16, 17, 18, 19),
    (14, 13, 12, 11, 10),
    (5, 6, 7, 8, 9),
    (4, 3, 2, 1, 0),
)

DIGITS = (
    ('111', '101', '101', '101', '111'),
    ('010', '110', '010', '010', '111'),
    ('111', '001', '111', '100', '111'),
    ('111', '001', '111', '001', '111'),
    ('101', '101', '111', '001', '001'),
    ('111', '100', '111', '001', '111'),
    ('111', '100', '111', '101', '111'),
    ('111', '001', '010', '010', '010'),
    ('111', '101', '111', '101', '111'),
    ('111', '101', '111', '001', '111'),
)

COLORS = (
    (28, 2, 2),
    (2, 15, 30),
    (2, 28, 8),
    (28, 13, 2),
    (20, 2, 28),
    (2, 25, 25),
)


class BitDogVotingBox:
    def __init__(self):
        self.button_a = Pin(5, Pin.IN, Pin.PULL_UP)
        self.button_b = Pin(6, Pin.IN, Pin.PULL_UP)
        self.joy_button = Pin(22, Pin.IN, Pin.PULL_UP)
        self.joy_x = ADC(27)
        self.joy_y = ADC(26)
        self.matrix = NeoPixel(Pin(7), 25)
        self.rgb_r = PWM(Pin(13))
        self.rgb_g = PWM(Pin(11))
        self.rgb_b = PWM(Pin(12))
        self.buzzer = PWM(Pin(21))
        self.buzzer.duty_u16(0)
        self.display = SSD1306_I2C(
            128,
            64,
            I2C(1, sda=Pin(14), scl=Pin(15), freq=400000),
        )

        self.candidates = []
        self.selected = 0
        self.voter = 0
        self.voter_name = 'JOGADOR'
        self.total_voters = 0
        self.voting = False
        self.awaiting_next = False
        self.connections = set()
        self.encrypted_connections = set()
        self.bonded_connections = set()
        self.bond_seen = False
        self.needs_advertise = False
        self.needs_idle_refresh = False
        self.commands = []
        self.last_move_ms = time.ticks_ms()
        self.last_confirm_ms = time.ticks_ms()
        self.last_next_ms = time.ticks_ms()
        self.joy_center_x = self._calibrate(self.joy_x)
        self.joy_neutral = True
        self.confirm_released = True
        self.next_released = True

        self.ble = bluetooth.BLE()
        self.ble.active(True)
        # O aplicativo encontra e conecta diretamente por BLE; nao e
        # necessario parear a placa no menu Bluetooth do Android.
        self.ble.config(gap_name=DEVICE_NAME)
        self.ble.irq(self._ble_irq)
        (
            (self.model_handle, self.manufacturer_handle),
            (self.rx_handle, self.tx_handle),
        ) = self.ble.gatts_register_services((_DEVICE_INFO, _UART))
        self.ble.gatts_write(self.model_handle, b'BitDogLab v6.3')
        self.ble.gatts_write(self.manufacturer_handle, b'BitDogLab')
        self.ble.gatts_set_buffer(self.rx_handle, 128, True)
        self._advertise()
        self._show_idle()

    def _calibrate(self, adc):
        total = 0
        for _ in range(20):
            total += adc.read_u16()
            time.sleep_ms(5)
        return total // 20

    def _advertise(self):
        name = DEVICE_NAME.encode()
        payload = bytearray(b'\x02\x01\x06')
        payload += bytes((len(name) + 1, 0x09)) + name
        # Aparencia 0x0200 = Generic Tag. Ajuda o Android a classificar a
        # placa como dispositivo visivel, sem fingir ser fone ou caixa de som.
        payload += b'\x03\x19' + struct.pack('<H', 0x0200)
        payload += b'\x03\x03' + struct.pack('<H', 0x180A)
        service_data = bytes(_UART_SERVICE)
        response = bytes((len(service_data) + 1, 0x07)) + service_data
        self.ble.gap_advertise(
            100_000,
            adv_data=payload,
            resp_data=response,
            connectable=True,
        )

    def _ble_irq(self, event, data):
        if event == _IRQ_CENTRAL_CONNECT:
            connection, _, _ = data
            self.connections.add(connection)
        elif event == _IRQ_CENTRAL_DISCONNECT:
            connection, _, _ = data
            self.connections.discard(connection)
            self.encrypted_connections.discard(connection)
            self.bonded_connections.discard(connection)
            # Reiniciar o anuncio aloca memoria e nao deve acontecer dentro
            # do callback do Bluetooth. O loop principal fara isso.
            self.needs_advertise = True
        elif event == _IRQ_ENCRYPTION_UPDATE:
            connection, encrypted, _, bonded, _ = data
            if encrypted:
                self.encrypted_connections.add(connection)
            else:
                self.encrypted_connections.discard(connection)
            if bonded:
                self.bonded_connections.add(connection)
                self.bond_seen = True
                self.needs_idle_refresh = True
        elif event == _IRQ_GATTS_WRITE:
            connection, value_handle = data
            if value_handle == self.rx_handle:
                value = bytes(self.ble.gatts_read(self.rx_handle))
                self.commands.append(value)

    def _notify(self, message):
        payload = (message + '\n').encode()
        for connection in tuple(self.connections):
            try:
                self.ble.gatts_notify(connection, self.tx_handle, payload)
            except OSError:
                pass

    def _set_rgb(self, red, green, blue):
        self.rgb_r.duty_u16(red * 257)
        self.rgb_g.duty_u16(green * 257)
        self.rgb_b.duty_u16(blue * 257)

    def _beep(self, frequency=880, duration_ms=70):
        self.buzzer.freq(frequency)
        self.buzzer.duty_u16(5000)
        time.sleep_ms(duration_ms)
        self.buzzer.duty_u16(0)

    def _matrix_clear(self):
        self.matrix.fill((0, 0, 0))
        self.matrix.write()

    def _matrix_number(self, number):
        color = COLORS[self.selected % len(COLORS)]
        digit = DIGITS[number % 10]
        self.matrix.fill((0, 0, 0))
        for row in range(5):
            for column in range(3):
                if digit[row][column] == '1':
                    self.matrix[MATRIX_MAP[row][column + 1]] = color
        self.matrix.write()

    def _show_idle(self):
        self.voting = False
        self.display.fill(0)
        self.display.text('BITDOG VOTE', 16, 5)
        self.display.text('Nome: BitDogVote', 0, 21)
        self.display.text('Visivel no BLE', 8, 37)
        self.display.text('Conecte no app', 4, 53)
        self.display.show()
        self._matrix_clear()
        self._set_rgb(0, 0, 35)

    def _show_ready(self):
        self.voting = False
        self.display.fill(0)
        self.display.text('URNA PRONTA', 16, 6)
        self.display.text('%d candidatos' % len(self.candidates), 8, 25)
        self.display.text('Inicie no app', 8, 44)
        self.display.show()
        self._matrix_clear()
        self._set_rgb(0, 25, 25)

    def _show_vote(self):
        if not self.candidates:
            self._show_ready()
            return
        name = self.candidates[self.selected][:12].upper()
        self.display.fill(0)
        self.display.text('ELEITOR %d/%d' % (self.voter + 1, self.total_voters), 0, 0)
        self.display.text(self.voter_name[:16].upper(), 0, 13)
        self.display.text('>%s' % name, 0, 28)
        self.display.text('L/R: MUDA', 0, 43)
        self.display.text('A: CONFIRMA', 0, 55)
        self.display.show()
        self._matrix_number(self.selected + 1)
        self._set_rgb(25, 12, 0)

    def _show_confirmed(self):
        self.display.fill(0)
        if self.awaiting_next:
            self.display.text('VOTO REGISTRADO', 0, 10)
            self.display.text('Passe a placa', 8, 31)
            self.display.text('B: PROXIMO', 16, 49)
        else:
            self.display.text('VOTACAO', 32, 8)
            self.display.text('CONCLUIDA', 28, 27)
            self.display.text('Veja o celular', 8, 48)
        self.display.show()
        self.matrix.fill((0, 25, 4))
        self.matrix.write()
        self._set_rgb(0, 35, 0)
        self._beep(988, 80)
        time.sleep_ms(50)
        self._beep(1319, 100)

    def _show_result_effect(self, correct, impostor):
        self.voting = False
        self.awaiting_next = False
        self.display.fill(0)
        if correct:
            self.display.text('ACERTARAM!', 20, 7)
            self.display.text('IMPOSTOR:', 28, 27)
            melody = (659, 784, 988, 1319)
            color = (0, 9, 1)
            rgb = (0, 12, 1)
        else:
            self.display.text('ERRARAM!', 32, 7)
            self.display.text('O IMPOSTOR ERA:', 4, 27)
            melody = (440, 392, 330, 262)
            color = (9, 0, 0)
            rgb = (12, 0, 0)
        self.display.text(impostor[:16].upper(), 0, 47)
        self.display.show()

        # Brilho propositalmente baixo para nao incomodar em uma matriz 5x5.
        for frequency in melody:
            self.matrix.fill(color)
            self.matrix.write()
            self._set_rgb(*rgb)
            self._beep(frequency, 95 if correct else 125)
            self._matrix_clear()
            self._set_rgb(0, 0, 0)
            time.sleep_ms(65)

        final_color = (0, 4, 0) if correct else (4, 0, 0)
        final_rgb = (0, 6, 0) if correct else (6, 0, 0)
        self.matrix.fill(final_color)
        self.matrix.write()
        self._set_rgb(*final_rgb)
        time.sleep_ms(1400)

        self._matrix_clear()
        self._set_rgb(0, 0, 5)
        self.display.fill(0)
        self.display.text('FIM DA RODADA', 12, 8)
        self.display.text('Resultado', 28, 28)
        self.display.text('exibido', 36, 40)
        self.display.text('Nova no app', 20, 54)
        self.display.show()

    def _handle_command(self, command):
        parts = command.strip().split('|')
        if not parts or not parts[0]:
            return
        action = parts[0].upper()
        if action == 'PING':
            self._notify('READY')
        elif action == 'X':
            self.candidates = []
            self.selected = 0
            self.awaiting_next = False
            self._show_ready()
            self._notify('ACK|X')
        elif action == 'C' and len(parts) >= 3:
            try:
                index = int(parts[1])
            except ValueError:
                return
            name = parts[2].strip()[:12] or 'jogador'
            while len(self.candidates) <= index:
                self.candidates.append('jogador')
            self.candidates[index] = name
            self._show_ready()
            self._notify('ACK|C|%d' % index)
        elif action == 'B' and len(parts) >= 3 and self.candidates:
            try:
                self.voter = int(parts[1])
                self.total_voters = int(parts[2])
            except ValueError:
                return
            if len(parts) >= 4:
                self.voter_name = parts[3].strip()[:16] or 'JOGADOR'
            else:
                self.voter_name = 'JOGADOR %d' % (self.voter + 1)
            self.selected = 0
            self.voting = True
            self.awaiting_next = False
            self.joy_neutral = False
            self.confirm_released = self.button_a.value() == 1
            self.next_released = self.button_b.value() == 1
            self._show_vote()
            self._notify('ACK|B|%d' % self.voter)
        elif action == 'R' and len(parts) >= 2:
            correct = parts[1] == '1'
            impostor = parts[2].strip()[:16] if len(parts) >= 3 else 'JOGADOR'
            self._show_result_effect(correct, impostor or 'JOGADOR')
            self._notify('ACK|R|%d' % (1 if correct else 0))

    def _process_commands(self):
        while self.commands:
            packet = self.commands.pop(0)
            for line in packet.decode('utf-8', 'ignore').splitlines():
                self._handle_command(line)

    def _maintain_connection(self):
        if self.needs_advertise:
            self.needs_advertise = False
            self._advertise()
            if not self.voting:
                self._show_idle()
        elif self.needs_idle_refresh and not self.voting:
            self.needs_idle_refresh = False
            self._show_idle()

    def _read_controls(self):
        now = time.ticks_ms()
        pressed = self.button_a.value() == 0

        if self.awaiting_next:
            next_pressed = self.button_b.value() == 0
            if not next_pressed:
                self.next_released = True
            elif (
                self.next_released
                and time.ticks_diff(now, self.last_next_ms) >= DEBOUNCE_MS
            ):
                self.next_released = False
                self.last_next_ms = now
                self.awaiting_next = False
                self.display.fill(0)
                self.display.text('PROXIMO ELEITOR', 4, 14)
                self.display.text('Aguardando app', 8, 36)
                self.display.show()
                self._set_rgb(0, 18, 32)
                self._beep(784, 60)
                self._notify('NEXT|%d' % self.voter)
            return

        if not self.voting or not self.candidates:
            return
        delta_x = self.joy_x.read_u16() - self.joy_center_x
        if abs(delta_x) < JOY_THRESHOLD // 2:
            self.joy_neutral = True
        elif (
            self.joy_neutral
            and time.ticks_diff(now, self.last_move_ms) >= DEBOUNCE_MS
        ):
            # Calibracao da BitDogLab: X positivo = direita.
            direction = 1 if delta_x > 0 else -1
            self.selected = (self.selected + direction) % len(self.candidates)
            self.joy_neutral = False
            self.last_move_ms = now
            self._show_vote()
            self._beep(420 + self.selected * 35, 28)

        if not pressed:
            self.confirm_released = True
        elif (
            self.confirm_released
            and time.ticks_diff(now, self.last_confirm_ms) >= DEBOUNCE_MS
        ):
            self.confirm_released = False
            self.last_confirm_ms = now
            voter = self.voter
            selected = self.selected
            self.voting = False
            self.awaiting_next = voter + 1 < self.total_voters
            self.next_released = self.button_b.value() == 1
            self._show_confirmed()
            self._notify('VOTE|%d|%d' % (voter, selected))

    def run(self):
        while True:
            self._maintain_connection()
            self._process_commands()
            self._read_controls()
            time.sleep_ms(20)


try:
    BitDogVotingBox().run()
except Exception as error:
    # Deixa o erro visivel no console USB sem reiniciar em loop silencioso.
    print('ERRO URNA BLE:', error)
    raise
