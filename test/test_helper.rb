$LOADED_FEATURES << "uart" unless $LOADED_FEATURES.include?("uart")

Machine.singleton_class.class_eval do
  attr_accessor :elapsed_us

  def uptime_us
    @elapsed_us ||= 0
  end

  def delay_ms(ms)
    @elapsed_us = uptime_us + ms * 1_000
  end
end

class FakeUART
  attr_reader :written

  def initialize
    @written = +""
    @rx = +""
    @replies = []
  end

  def queue_rx(bytes)
    @rx << bytes.pack("C*")
    self
  end

  def queue_reply(bytes)
    @replies << bytes
    self
  end

  def write(str)
    @written << str
    queue_rx(@replies.shift) unless @replies.empty?
    str.bytesize
  end

  def flush; end

  def clear_rx_buffer
    @rx = +""
  end

  def readpartial(n)
    return nil if @rx.empty?
    chunk = @rx.byteslice(0, n)
    @rx = @rx.byteslice(chunk.bytesize..) || +""
    chunk
  end
end

require "scservo"
