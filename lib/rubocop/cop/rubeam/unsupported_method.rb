# frozen_string_literal: true

module RuboCop
  module Cop
    module Rubeam
      # Methods that aren't on RuBEAM. Calling one raises, but maybe not before the
      # line that has it runs.
      #
      # @example
      #   # bad
      #   eval("1 + 1")
      #   Open3.capture2("sort", stdin_data: text)
      #   Enumerator.new { |y| y << 1 }
      #   Random.new(42)
      #   OpenSSL::PKey::RSA.generate(2048)
      #   context.verify_callback = ->(ok, store) { ok }
      #
      #   # good
      #   `sort #{path.shellescape}`
      class UnsupportedMethod < Base
        # called on nothing
        OWN = {
          eval: "Use `public_send(name)` or `instance_eval(source)`, which doesn't see the local variables.",
          refine: "Use a module's method.", using: "Refinements aren't compiled.",
          trap: "Signals can't be handled: SIGTERM runs `at_exit`'s blocks.",
          spawn: "Use `system` or backticks.", fork: "Use a thread.",
          srand: "Random numbers can't be made to repeat.", Complex: "There are no complex numbers.",
        }.freeze
        KEYS = "Keys can be read, not made: make them with the `openssl` command."
        CERTIFICATES = "Certificates and keys are read from PEM or DER, and made with the `openssl` command."
        # settings of a TLS connection that raise when they're given anything but nil
        SETTINGS = {
          verify_callback: "Use `verify_mode`, or a `cert_store` with what you trust.", servername_cb: "Give each name a server of its own.",
          alpn_select_cb: "Use `alpn_protocols`, in the order you prefer.", ciphersuites: "Leave it out.", ecdh_curves: "Leave it out.",
          security_level: "Leave it out.",
        }.freeze
        # `Const.name`; :* is any of its methods
        ON = {
          "Open3" => { "*": "Use backticks or `system`." },
          "IO" => { popen: "Use backticks or `system`.", select: "Use a thread for each socket.", pipe: "Use a `Queue`." },
          "Process" => { spawn: "Use `system` or backticks.", fork: "Use a thread.", daemon: "Start it in the background from outside." },
          "Signal" => { trap: "Signals can't be handled: SIGTERM runs `at_exit`'s blocks." },
          "Kernel" => { eval: "Use `public_send(name)`.", spawn: "Use `system` or backticks.", fork: "Use a thread.", trap: "Signals can't be handled." },
          "Enumerator" => { new: "Give back an Array, or take a block and `yield`." },
          "Fiber" => { new: "Use a thread and a `Queue`.", yield: "Use a thread and a `Queue`.", schedule: "Use a thread." },
          "Ractor" => { "*": "Use a thread: each runs on a core of its own." },
          "ObjectSpace" => { each_object: "Keep a list of the objects.", "trace_object_allocations": "Use RUBEAM_PROFILE_MEMORY." },
          "TracePoint" => { "*": "Use RUBEAM_PROFILE." },
          "RubyVM" => { "*": "There's no RubyVM." },
          "UDPSocket" => { "*": "Only TCP and Unix sockets work." },
          "URI" => { open: "Use `Net::HTTP.get(uri)`, which follows no redirects." },
          "OpenSSL::X509::Request" => { "*": CERTIFICATES }, "OpenSSL::X509::CRL" => { "*": CERTIFICATES },
          "OpenSSL::PKCS12" => { "*": CERTIFICATES }, "OpenSSL::PKCS7" => { "*": CERTIFICATES }, "OpenSSL::BN" => { "*": "Use an Integer." },
          "OpenSSL::PKey" => { generate_key: KEYS, generate_parameters: KEYS },
          "OpenSSL::PKey::RSA" => { generate: KEYS }, "OpenSSL::PKey::EC" => { generate: KEYS },
          "ActionController::Live::SSE" => { new: "Its events would arrive together at the end. Use Action Cable." },
        }.freeze
        MSG = "RuBEAM doesn't have `%<what>s`. %<use>s"
        MSG_SEED = "RuBEAM has no `Random.new` with a seed: the numbers wouldn't be Ruby's. Keep the numbers you need."

        def on_send(node)
          name = node.method_name
          to = node.receiver
          if to.nil?
            offend(node, name, OWN[name]) if OWN[name] && !defined_here?(name) && (node.arguments? || node.block_node || name == :fork)
          elsif (use = SETTINGS[name.to_s.delete_suffix("=").to_sym]) && node.assignment_method? && !node.first_argument&.nil_type?
            offend(node, name, use)
          elsif to.const_type? then on_constant(node, to.source.delete_prefix("::"), name)
          elsif name == :binding && to.const_type? then offend(node, name, "")
          end
        end

        def on_pair(node)
          use = SETTINGS[node.key.value] if node.key.sym_type? && !node.value.nil_type?
          return unless use

          # (`Net::HTTP.start(…, verify_callback: …)`, `context.set_params(…)`)
          call = node.each_ancestor(:send).first
          offend(node, "#{node.key.value}:", use) if call&.method?(:start) || call&.method?(:set_params)
        end

        private

        def on_constant(node, const, name)
          return add_offense(node, message: MSG_SEED) if const == "Random" && name == :new && node.arguments?

          return offend(node, "#{const}.new", made(const)) if name == :new && made(const) && !reads?(node)

          use = ON[const]&.values_at(name, :*)&.compact&.first
          offend(node, "#{const}.#{name}", use) if use
        end

        # (`new` reads what it's given, a PEM text; without one, or with a number of bits, it makes one)
        def made(const)
          { "OpenSSL::PKey::RSA" => KEYS, "OpenSSL::PKey::EC" => KEYS, "OpenSSL::X509::Certificate" => CERTIFICATES }[const]
        end

        def reads?(node) = node.arguments? && !node.first_argument.int_type?

        def offend(node, what, use) = add_offense(node, message: format(MSG, what:, use:).strip)

        # an app's own method of that name
        def defined_here?(name) = processed_source.ast.each_node(:any_def).any? { |d| d.method_name == name }
      end
    end
  end
end
