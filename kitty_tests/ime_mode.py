from kitty_tests.base import BaseTest, parse_bytes

PREFIX = b'\x1b]57426;pico;ime;enabled='
OFF = PREFIX + b'0\x07'
ON = PREFIX + b'1\x1b\\'


class TestDisableIME(BaseTest):

    def test_ime_enabled_per_screen(self):
        s, other = self.create_screen(), self.create_screen()
        self.assertFalse(s.ime_disabled)
        for byte in OFF[:-1]:
            parse_bytes(s, bytes((byte,)))
        self.assertFalse(s.ime_disabled)
        parse_bytes(s, OFF[-1:] + OFF)
        self.assertTrue(s.ime_disabled)
        self.assertFalse(other.ime_disabled)
        parse_bytes(s, ON[:-1])
        self.assertTrue(s.ime_disabled)
        parse_bytes(s, ON[-1:] + ON)
        self.assertFalse(s.ime_disabled)
        self.ae([], s.callbacks.notifications)

    def test_resets_clear_ime_disabled(self):
        for reset in (b'\x1bc', b'\x1b[!p'):
            s = self.create_screen()
            parse_bytes(s, OFF)
            self.assertTrue(s.ime_disabled)
            parse_bytes(s, reset)
            self.assertFalse(s.ime_disabled)

    def test_unrelated_osc_1337_is_not_swallowed(self):
        s = self.create_screen()
        parse_bytes(s, OFF + b'\x1b]1337;SetUserVar=FOO=YmFy\x07')
        self.ae([(1337, 'SetUserVar=FOO=YmFy')], s.callbacks.notifications)
        self.assertTrue(s.ime_disabled)

    def test_invalid_values_are_ignored(self):
        s = self.create_screen()
        for val in (b'', b'MA==', b'0x', b'00', b'2', b'false'):
            parse_bytes(s, PREFIX + val + b'\x07')
            self.assertFalse(s.ime_disabled)
        for msg in (
            b'1337;SetUserVar=ime_enabled=MA==', b'57426;other;ime;enabled=0',
            b'57426pico;ime;enabled=0', b'57426;pico;IME;enabled=0',
        ):
            parse_bytes(s, b'\x1b]' + msg + b'\x07')
            self.assertFalse(s.ime_disabled)
        parse_bytes(s, OFF + b'\x1b]57426;pico;ime;mode=en\x07')
        self.assertTrue(s.ime_disabled)
        parse_bytes(s, OFF + PREFIX + b'1extra\x07')
        self.assertTrue(s.ime_disabled)

    def test_ime_disabled_is_writable(self):
        s = self.create_screen()
        parse_bytes(s, OFF)
        s.ime_disabled = False
        self.assertFalse(s.ime_disabled)
        parse_bytes(s, OFF)
        self.assertTrue(s.ime_disabled)
