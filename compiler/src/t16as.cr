require "option_parser"

# Reads a source file into lines, splicing in any `.include "path"` line's
# own lines recursively (resolved relative to the including file's own
# directory, like C's `#include "..."`). `seen` tracks already-included
# absolute paths so a diamond dependency - two files both including a
# third - only pulls that third file in once; without this, its labels
# would be defined (and its code emitted) twice, and every internal jump
# inside the first copy would resolve to the second copy's addresses.
def read_source(path : String, seen : Set(String)) : Array(String)
  abs_path = File.expand_path(path)
  return [] of String if seen.includes?(abs_path)
  seen << abs_path

  lines = [] of String
  File.read_lines(abs_path).each do |raw_line|
    if match = raw_line.strip.match(/^\.include\s+"([^"]+)"$/)
      inc_path = File.expand_path(match[1], File.dirname(abs_path))
      lines.concat(read_source(inc_path, seen))
    else
      lines << raw_line
    end
  end
  lines
end

class T16as
  VERSION = "0.1.0"
  property aliases = {} of String => String
  property opcodes = {} of String => String
  property registers = {} of String => String

  def initialize
    # aliases for tiny16 computer
    self.aliases = {
      "JMP" => "JALR X0 BA",
      "JSR" => "JALR RA BA",
      "RET" => "JALR X0 RA",
    }

    # opcodes for tiny16 computer
    self.opcodes = {
      "NOP"  => "00000000",
      "IN"   => "00000001",
      "OUT"  => "00000010",
      "SET"  => "00000011",
      "CLR"  => "00000100",
      "CMP"  => "00000101",
      "STAT" => "00000110",
      "INT"  => "00001110",
      "HLT"  => "00001111",
      "LLI"  => "0001",
      "LUI"  => "0010",
      "LD"   => "00110000",
      "ST"   => "00110001",
      "LDP"  => "00110010",
      "STP"  => "00110011",
      "ADD"  => "01000000",
      "SUB"  => "01000100",
      "ADC"  => "01001000",
      "SBC"  => "01001100",
      "MLT"  => "01010000",
      "DIV"  => "01010100",
      "MOD"  => "01011000",
      "AND"  => "01100000",
      "OR"   => "01100100",
      "XOR"  => "01101000",
      "NOT"  => "01101100",
      "SLA"  => "01110000",
      "SRA"  => "01110100",
      "SLL"  => "01111000",
      "SRL"  => "01111100",
      "ADDI" => "01000010",
      "SUBI" => "01000110",
      "ADCI" => "01001010",
      "SBCI" => "01001110",
      "MLTI" => "01010010",
      "DIVI" => "01010110",
      "MODI" => "01011010",
      "ANDI" => "01100010",
      "ORI"  => "01100110",
      "XORI" => "01101010",
      "NOTI" => "01101110",
      "SLAI" => "01110010",
      "SRAI" => "01110110",
      "SLLI" => "01111010",
      "SRLI" => "01111110",
      "ADDP" => "01000001",
      "SUBP" => "01000101",
      "ADCP" => "01001001",
      "SBCP" => "01001101",
      "MLTP" => "01010001",
      "DIVP" => "01010101",
      "MODP" => "01011001",
      "ANDP" => "01100001",
      "ORP"  => "01100101",
      "XORP" => "01101001",
      "NOTP" => "01101101",
      "SLAP" => "01110001",
      "SRAP" => "01110101",
      "SLLP" => "01111001",
      "SRLP" => "01111101",
      "JALR" => "10000000",
      "BEQ"  => "10010000",
      "BNE"  => "10010001",
      "BLT"  => "10010010",
      "BGE"  => "10010011",
      "BZS"  => "10010000",
      "BZC"  => "10010001",
      "BNS"  => "10010010",
      "BNC"  => "10010011",
      "BCS"  => "10010100",
      "BCC"  => "10010101",
      "BOS"  => "10010110",
      "BOC"  => "10010111",
      "PSH"  => "10100000",
      "POP"  => "10100001",
    } of String => String

    self.registers = {
      "ZERO" => "0000",
      "PC"   => "0001",
      "SP"   => "0010",
      "BA"   => "0011",
      "RA"   => "0100",
      "S0"   => "0101",
      "S1"   => "0110",
      "S2"   => "0111",
      "S3"   => "1000",
      "S4"   => "1001",
      "A0"   => "1010",
      "A1"   => "1011",
      "A2"   => "1100",
      "A3"   => "1101",
      "A4"   => "1110",
      "A5"   => "1111",
      "X0"   => "0000",
      "X1"   => "0001",
      "X2"   => "0010",
      "X3"   => "0011",
      "X4"   => "0100",
      "X5"   => "0101",
      "X6"   => "0110",
      "X7"   => "0111",
      "X8"   => "1000",
      "X9"   => "1001",
      "X10"  => "1010",
      "X11"  => "1011",
      "X12"  => "1100",
      "X13"  => "1101",
      "X14"  => "1110",
      "X15"  => "1111",
      "zero" => "0000",
      "pc"   => "0001",
      "sp"   => "0010",
      "ba"   => "0011",
      "ra"   => "0100",
      "s0"   => "0101",
      "s1"   => "0110",
      "s2"   => "0111",
      "s3"   => "1000",
      "s4"   => "1001",
      "a0"   => "1010",
      "a1"   => "1011",
      "a2"   => "1100",
      "a3"   => "1101",
      "a4"   => "1110",
      "a5"   => "1111",
      "x0"   => "0000",
      "x1"   => "0001",
      "x2"   => "0010",
      "x3"   => "0011",
      "x4"   => "0100",
      "x5"   => "0101",
      "x6"   => "0110",
      "x7"   => "0111",
      "x8"   => "1000",
      "x9"   => "1001",
      "x10"  => "1010",
      "x11"  => "1011",
      "x12"  => "1100",
      "x13"  => "1101",
      "x14"  => "1110",
      "x15"  => "1111",
    } of String => String
  end

  # Parses a hex (0x..), binary (0b..), char ('c'), or decimal literal into
  # its integer value. Shared by .text/.data addresses, .word values, and
  # .fill's size/fill-value arguments.
  private def parse_literal(val : String) : Int32
    if val.starts_with?("0x")
      val[2..-1].to_i(16)
    elsif val.starts_with?("0b")
      val[2..-1].to_i(2)
    elsif val.starts_with?("'") && val.ends_with?("'") && val.size == 3
      val[1].ord
    else
      val.to_i
    end
  end

  def compile(lines : Array(String), origin : Int32 = 0) : {Array(String), Array(Int32), Int32, Int32?, Int32}
    program = lines

    # remove comments, extra space and empty lines
    program = program.map { |line| line.split(";")[0].strip }.reject(&.empty?)

    # Remove commas and collapse extra spaces - but leave the contents of
    # any quoted string literal untouched. These used to run as plain
    # line-wide gsubs, which silently ate commas (and collapsed
    # deliberate spacing) inside string literals like "Hello, Tiny16!".
    program = program.map do |line|
      if line.includes?("\"")
        parts = line.split("\"")
        parts[0] = parts[0].gsub(",", " ").gsub(/\s+/, " ")
        parts[-1] = parts[-1].gsub(",", " ").gsub(/\s+/, " ") if parts.size > 1
        parts.join("\"")
      else
        line.gsub(",", " ").gsub(/\s+/, " ")
      end
    end

    puts "resolving .text/.data/.fill directive arguments"
    # Resolve each directive's hex/binary/char/decimal argument(s) to plain
    # decimal numbers right now, before they reach the generic hex-literal
    # pass further below (which rewrites any bare "0x..." token on *any*
    # line - directives included - into a raw binary string, leaving
    # nothing recognizable as a number by the time later passes run).
    program = program.map do |line|
      if match = line.match(/^\.(text|data)\s+(\S+)$/)
        ".#{match[1]} #{parse_literal(match[2])}"
      elsif match = line.match(/^\.fill\s+(\S+)(?:\s+(\S+))?$/)
        fill_size = parse_literal(match[1])
        fill_value = match[2]? ? parse_literal(match[2].not_nil!) : 0
        ".fill #{fill_size} #{fill_value}"
      else
        line
      end
    end

    puts "converting .word directives to raw binary"
    # .word takes a hex/binary/decimal/char literal (resolved immediately,
    # right here) or a :label reference (left as-is - resolved once every
    # label's address is known, in the label-position-replace pass below).
    word_regex = /^(?:([a-zA-Z][a-zA-Z0-9_]*):\s*)?\.word\s+(\S+)$/
    program = program.map do |line|
      if match = line.match(word_regex)
        label = match[1]?
        val = match[2]

        new_line = if val.starts_with?(":")
                     ".word #{val}"
                   else
                     value = parse_literal(val)

                     if value > 0xFFFF
                       STDERR.puts "warning: .word value #{val} exceeds 16 bits, truncating"
                       value &= 0xFFFF
                     end

                     value.to_s(2).rjust(16, '0')
                   end

        label ? "#{label}: #{new_line}" : new_line
      else
        line
      end
    end

    puts "expanding immediates on *I ALU ops to LLI + register form"
    # ADDI/SUBI/etc have a native 4-bit immediate path in hardware (see
    # controller.v), so they only need expanding when the value doesn't fit
    # (> 15). CMPI has no native hardware form at all (CMP never has an
    # immediate path), so it always expands.
    native_immediate_ops = ["ADDI", "SUBI", "ADCI", "SBCI", "MLTI", "DIVI", "MODI",
                             "ANDI", "ORI", "XORI", "NOTI", "SLAI", "SRAI", "SLLI", "SRLI"]
    always_expand_ops = ["CMPI"]
    imm_regex = /^(?:([a-zA-Z][a-zA-Z0-9_]*):\s*)?(#{(native_immediate_ops + always_expand_ops).join("|")})\s+(\S+)\s+(0x[0-9a-fA-F]+|'.')$/
    expanded = [] of String
    program.each do |line|
      if match = line.match(imm_regex)
        label = match[1]?
        mnemonic = match[2]
        dest = match[3]
        imm = match[4]

        value = imm.starts_with?("0x") ? imm[2..-1].to_i(16) : imm[1].ord

        if value > 15 || always_expand_ops.includes?(mnemonic)
          if value > 255
            STDERR.puts "warning: immediate #{imm} on #{mnemonic} #{dest} exceeds 8 bits, truncating"
            value &= 0xFF
          end

          # ADDI -> ADD, SUBI -> SUB, etc: the non-immediate form is the
          # mnemonic with the trailing 'I' dropped.
          base = mnemonic[0..-2]
          val_bin = value.to_s(2).rjust(8, '0')

          lli_line = "LLI A5 #{val_bin}"
          lli_line = "#{label}: #{lli_line}" if label
          expanded << lli_line
          expanded << "#{base} #{dest} A5"
          next
        end
      end
      expanded << line
    end
    program = expanded
    puts program

    puts "replacing aliases"
    regex = /(#{aliases.keys.join("|")})(?=\s|$)/
    program.each_with_index do |line, index|
      if line.match(regex)
        program[index] = line.gsub(regex) do |match|
          aliases[match]
        end
      end
      if line.includes? "PSHR"
        program[index] = line.gsub("PSHR", "PSH RA")
        program.insert(index + 1, "PSH S4")
        program.insert(index + 1, "PSH S3")
        program.insert(index + 1, "PSH S2")
        program.insert(index + 1, "PSH S1")
        program.insert(index + 1, "PSH S0")
      end
      if line.includes? "POPR"
        program[index] = line.gsub("POPR", "POP S4")
        program.insert(index + 1, "POP RA")
        program.insert(index + 1, "POP S0")
        program.insert(index + 1, "POP S1")
        program.insert(index + 1, "POP S2")
        program.insert(index + 1, "POP S3")
      end
    end
    puts program

    puts "replacing characters with 8-bit ascii binary"
    program = program.map do |line|
      line.gsub(/'.'/) do |match|
        match[1].ord.to_s(2).rjust(8, '0')
      end
    end
    puts program

    puts "replace strings with 16-bit ascii binary"
    program = program.map do |line|
      if line.includes? "\""
        parts = line.split("\"")
        values = parts[1].gsub("\"", "").bytes.map(&.to_s(2).rjust(16, '0'))
        values[0] = parts[0] + values[0]
        values
      else
        line
      end
    end.flatten
    puts program

    puts "replacing LDI with LLI and LUI"
    # Built as a fresh array rather than mutated in place: inserting while
    # iterating with each_with_index only happened to work for programs with
    # at most one or two label-using lines. With more than that, the
    # compounding inserts shift the iterator past the array's real bounds
    # and crash with an IndexError.
    expanded = [] of String
    program.each do |line|
      if match = line.match(/LDI.*0x([0-9a-fA-Z]+)$/)
        if capture = match.captures[0]
          value = capture.to_i(16)
          upper = (value >> 8).to_s(2).rjust(8, '0')
          lower = (value & 0xFF).to_s(2).rjust(8, '0')

          lui_line = line.gsub("LDI", "LUI").gsub(/0x[0-9A-Z]+$/, upper)
          lli_line = line.gsub("LDI", "LLI").gsub(/0x[0-9A-Z]+$/, lower)
          lli_line = lli_line.gsub(/^[0-9a-zA-Z_]+:/, "")

          expanded << lui_line
          expanded << lli_line
          next
        end
      end

      if match = line.match(/LDI.*(:[0-9a-zA-Z_]+)$/)
        lui_line = line.gsub("LDI", "LUI")
        lli_line = line.gsub("LDI", "LLI").gsub(/^[0-9a-zA-Z_]+:/, "")

        expanded << lui_line
        expanded << lli_line
        next
      end

      # LDI with a character literal: by this point the earlier char-literal
      # pass has already turned 'c' into a raw 8-bit binary string with no
      # "0x" prefix, so the hex-pattern case above never matches it. A
      # single-byte literal always has an upper byte of 0.
      if match = line.match(/LDI.*([01]{8})$/)
        lui_line = line.gsub("LDI", "LUI").gsub(/[01]{8}$/, "00000000")
        lli_line = line.gsub("LDI", "LLI").gsub(/^[0-9a-zA-Z_]+:/, "")

        expanded << lui_line
        expanded << lli_line
        next
      end

      if match = line.match(/(?:^([a-zA-Z][a-zA-Z0-9_]*):\s*)?(JALR|BEQ|BNE|BLT|BGE|BZS|BZC|BNS|BNC|BCS|BCC|BOS|BOC).*(:[0-9a-zA-Z_]+)$/)
        if capture = match.captures[2]
          label = match.captures[0]?
          lui_line = "LUI BA #{capture}"
          lui_line = "#{label}: #{lui_line}" if label

          # A leading label belongs on the first instruction of this
          # expansion (what a jump to it should actually land on), not on
          # the branch itself anymore.
          branch_line = line.gsub(/:[a-zA-Z][a-zA-Z0-9_]*$/, "").gsub(/^[a-zA-Z][a-zA-Z0-9_]*:\s*/, "")

          expanded << lui_line
          expanded << "LLI BA #{capture}"
          expanded << branch_line
          next
        end
      end

      expanded << line
    end
    program = expanded
    puts program

    puts "zero-padding LLI/LUI hex immediates to a full byte"
    # LLI/LUI take an 8-bit immediate, but a user may write it with a
    # single hex digit (e.g. "LLI s2, 0xC"). The generic hex-to-binary
    # pass below converts each hex digit independently into its own
    # 4-bit nibble, so a single-digit literal would only contribute 4
    # bits instead of 8 - the line's final 16-bit right-padding (see
    # below) then lands that nibble in the upper half of the immediate
    # byte instead of the lower half (0xC -> 0xC0 instead of 0x0C).
    # Native 4-bit ALU immediates (ADDI/ANDI/etc, value <= 15) are
    # exactly one hex digit by construction and must stay that way -
    # they use the opposite (4-bit) field width - so only LLI/LUI are
    # padded here.
    program = program.map do |line|
      line.gsub(/^((?:[a-zA-Z][a-zA-Z0-9_]*:\s*)?(?:LLI|LUI)\s+\S+\s+)0x([0-9a-fA-F]+)$/) do
        digits = $2
        digits = "0" + digits if digits.size.odd?
        "#{$1}0x#{digits}"
      end
    end

    puts "replacing hex 0x? numbers with binary"
    program = program.map do |line|
      line.gsub(/0x[0-9a-fA-F]+/) do |match|
        match[2..-1].chars.map { |c| c.to_i(16).to_s(2).rjust(4, '0') }.join
      end
    end
    puts program

    puts "replacing hex 0b? numbers with binary"
    program = program.map do |line|
      line.gsub(/0b[0-1]+/) do |match|
        match[2..-1].chars.map { |c| c.to_i(2).to_s(2).rjust(4, '0') }.join
      end
    end
    puts program

    # Walk the program assigning each remaining line an absolute address,
    # honoring .text/.data section directives - which jump the running
    # address instead of emitting a word of their own - .fill, which
    # records the output's total size/fill-value instead of emitting a
    # word - and .end, which truncates everything after it. --org shifts
    # every section address uniformly, so a whole sectioned program can
    # still be relocated as a unit (e.g. for depositing via drumon's "w"
    # command). .fill's size is absolute (not origin-shifted) - it
    # describes the fixed total size of the output image, same as
    # memory.v's word count, regardless of where the program itself sits
    # within it.
    labels = {} of String => Int32
    addresses = [] of Int32
    entry_addr = origin
    seen_text_section = false
    fill_size = nil.as(Int32?)
    fill_value = 0
    current_addr = origin
    resolved = [] of String
    program.each do |line|
      break if line == ".end"

      if match = line.match(/^\.(text|data)\s+(\S+)$/)
        current_addr = origin + match[2].to_i
        if match[1] == "text" && !seen_text_section
          entry_addr = current_addr
          seen_text_section = true
        end
        next
      end

      if match = line.match(/^\.fill\s+(\S+)\s+(\S+)$/)
        STDERR.puts "warning: multiple .fill directives, last one wins" if fill_size
        fill_size = match[1].to_i
        fill_value = match[2].to_i
        next
      end

      if line.matches?(/^[a-zA-Z][a-zA-Z0-9_]*:\s/)
        labels[line.split(": ")[0]] = current_addr
        line = line.split(": ")[1].strip
      end

      resolved << line
      addresses << current_addr
      current_addr += 1
    end
    program = resolved
    puts "identifying labels: #{labels}"

    # replace labels with position
    puts "replacing labels with position"
    program.each_with_index do |line, index|
      if line.matches?(/:[a-zA-Z][a-zA-Z0-9_]*$/)
        label = line.split(":")[1].strip
        addr = labels[label]

        if line.starts_with?(".word") # full 16-bit address, not split into upper/lower
          program[index] = addr.to_s(2).rjust(16, '0')
        elsif line.includes?("LUI") # upper 8 bits of address
          replace = (addr >> 8).to_s(2).rjust(8, '0')
          program[index] = line.gsub(/:[a-zA-Z][a-zA-Z0-9_]*$/, "#{replace}")
        else
          # lower 8 bits of address - addr can be >= 256 (any program
          # with more than 256 words of code before a label), and
          # without masking, the binary string grows past 8 bits and
          # silently shifts this instruction's field boundaries (the
          # combined line still happens to fit back into 4 hex digits
          # whenever the resulting value's leading bits are 0, so this
          # doesn't show up as a malformed line - it just quietly
          # targets the wrong register/immediate).
          replace = (addr & 0xFF).to_s(2).rjust(8, '0')
          program[index] = line.gsub(/:[a-zA-Z][a-zA-Z0-9_]*$/, "#{replace}")
        end
      end
    end
    puts program

    puts "replacing opcodes with binary"
    regex = /(#{opcodes.keys.join("|")})(?=\s|$)/
    program = program.map do |line|
      line.gsub(regex) do |match|
        opcodes[match]
      end
    end
    puts program

    puts "replacing registers with binary"
    program = program.map do |line|
      line.gsub(/(#{registers.keys.join("|")})(?=\s|$)/) do |match|
        registers[match]
      end
    end
    puts program

    puts "left justify all lines to 16 bits"
    program = program.map do |line|
      line.gsub(" ", "").ljust(16, '0')
    end
    puts program

    return {program, addresses, entry_addr, fill_size, fill_value}
  end
end

origin = 0
output_file = "program.hex"
OptionParser.parse do |parser|
  parser.banner = "Usage: t16as [--org ADDR] [--out FILE] file.s"
  parser.on("--org ADDR", "Starting address (decimal or 0x-prefixed hex) this " \
            "program's labels/branch targets are computed for. Defaults to 0 " \
            "(a program assembled to run starting at address 0). Pass the " \
            "address you intend to deposit it at via drumon's \"w\" command " \
            "otherwise. Added as a base offset to every .text/.data section " \
            "address too, if the file uses any.") do |addr|
    origin = addr.starts_with?("0x") ? addr[2..-1].to_i(16) : addr.to_i
  end
  parser.on("--out FILE", "Output file (default: program.hex).") do |path|
    output_file = path
  end
end

input_file = ARGV[0]? || (STDERR.puts "usage: t16as [--org ADDR] [--out FILE] file.s"; exit(1))
lines = read_source(input_file, Set(String).new)

t16as = T16as.new
program, addresses, entry_addr, fill_size, fill_value = t16as.compile(lines, origin)
hex_words = program.map { |line| line.to_i(2).to_s(16).rjust(4, '0').upcase }

# Collapse (address, word) pairs into a map, keyed by final address - a
# plain index into `program` no longer lines up with the actual address
# once .text/.data sections jump the running address around.
words_by_addr = {} of Int32 => String
addresses.each_with_index do |addr, i|
  if words_by_addr.has_key?(addr)
    STDERR.puts "warning: address 0x#{addr.to_s(16).rjust(4, '0').upcase} " \
                "written more than once (overlapping .text/.data sections?)"
  end
  words_by_addr[addr] = hex_words[i]
end

if s = fill_size
  fill_word = fill_value.to_s(16).rjust(4, '0').upcase
  image = Array.new(s, fill_word)
  words_by_addr.each do |addr, word|
    if addr < s
      image[addr] = word
    else
      STDERR.puts "warning: address 0x#{addr.to_s(16).rjust(4, '0').upcase} " \
                  "exceeds .fill size #{s}, dropping"
    end
  end
  File.open(output_file, "w") { |f| image.each { |w| f.puts w } }
else
  sorted = words_by_addr.to_a.sort_by { |(addr, _)| addr }
  File.open(output_file, "w") { |f| sorted.each { |(_, word)| f.puts word } }

  # Group into contiguous runs so a program with more than one section
  # (e.g. .text and .data at different addresses) prints one paste-ready
  # "w" command per run, instead of a single command that assumes
  # everything sits back-to-back.
  runs = [] of Array({Int32, String})
  sorted.each do |pair|
    addr, _ = pair
    if runs.empty? || addr != runs[-1][-1][0] + 1
      runs << [pair]
    else
      runs[-1] << pair
    end
  end

  puts ""
  runs.each_with_index do |run, i|
    start_addr = run[0][0]
    words = run.map { |(_, word)| word }
    puts "Paste into drumon to deposit this program at 0x#{start_addr.to_s(16).rjust(4, '0').upcase}:"
    puts "w#{start_addr.to_s(16).rjust(4, '0').upcase} #{words.join(" ")}"
    puts "" if i < runs.size - 1
  end
  puts "Then run it with: e#{entry_addr.to_s(16).rjust(4, '0').upcase}"
end
