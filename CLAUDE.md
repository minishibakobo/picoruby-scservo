# picoruby-scservo

A PicoRuby gem in pure Ruby, without a C extension. It mirrors github.com/m5stack/StackChan FTServo_Arduino (SCS.cpp + SCSCL.cpp).

## Public API

Keep these signatures and return values, because existing programs use them:

- `SCServo.new(uart, id:)`
- `write_pos(pos, time_ms: 0, speed: 0)` — move to absolute position (0-4095)
- `read_pos` — returns unsigned position or nil (retries up to 3 times)
- `enable_torque(on = true)` — torque enable/disable
- `set_mode(mode)` — `:position` or `:pwm`

## Protocol implementation notes

UART1 TX does not echo onto RX on StackChan, so the status packet follows a write or read request directly.

- `READ_TIMEOUT_MS` is the budget of each read, generous against less than 1 ms at 1 Mbps.
- `CHECKHEAD_MAX_SKIP` is how many bytes are scanned for the 0xFF 0xFF header before giving up.

### Wire encoding

Position and speed/time are big-endian u16 (`encode_word`/`decode_word`).
`write_pos` bundles POS(2) + TIME(2) + SPEED(2) in a single INSTR_WRITE to
REG_GOAL_POS_L (6 data bytes + 1 register address = 7 params, LEN = 9).

### read_pos retry semantics

`read_pos` retries up to 3 times on any failure (timeout, id mismatch,
length mismatch, checksum mismatch). Each attempt calls `clear_rx_buffer`
before sending the READ packet. Return `nil` only after all attempts
are exhausted.

## PicoRuby compatibility

- Keep these out of `mrblib/`, so that the code also runs on mruby/c: `defined?` (use
  `Object.const_defined?(:Sym)`), `Hash#fetch`, `String#reverse`, `String#rjust`, inline `rescue`, `proc`,
  `lambda`. The tests run on mruby only, so they do not catch these.

## picoruby-uart on-device API pitfalls

When wiring this driver to a real UART on ESP32:

- **Unit symbols**: use `:ESP32_UART0`, `:ESP32_UART1`, or `:ESP32_UART2`. Any other name, such as `:UART1`, is
  invalid and has crashed the board with a Guru Meditation.
- **`write` argument must be String**: convert byte arrays with
  `array.pack('C*')` before calling `uart.write(...)`. Passing an Array
  raises `TypeError`.
- **`read(n)` does not wait**: it returns nil until n bytes have arrived. Use `readpartial(n)` in a poll loop, as
  `SCServo#read_bytes` does with `Machine.uptime_us` as the deadline clock.

## On-device require name

The gem is named `picoruby-scservo` in the build config, but on-device
the `picoruby-` prefix is stripped:

```ruby
require 'scservo'   # correct
require 'picoruby-scservo'  # LoadError on device
```

## Checks

`picorake test` or `rake test` runs `test/` on the PicoRuby VM of `pico.lock`. Run it after a change to `mrblib/`
or `test/`. `pico lock` writes `pico.lock`; do not edit it by hand.

These are characterization tests: they pin the wire protocol that `mrblib/scservo.rb` has. The source of truth is
`mrblib/scservo.rb`. If a test expectation and the implementation diverge, recompute the expectation from the
implementation, and do not change `mrblib/scservo.rb` to match a test.

## Git

- Conventional Commits: `feat` / `fix` / `docs` / `test` / `refactor` / `chore`.
- Imperative mood, English only.
- No comments. Code carries How, tests carry What (the test name), commit log carries Why. Keep only what the toolchain reads (magic comments, type annotations, rigor/steep directives).
