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
      #   Post.extending { def total = count }
      #   OpenSSL::PKey::RSA.generate(2048)
      #   context.verify_callback = ->(ok, store) { ok }
      #
      #   # good
      #   `sort #{path.shellescape}`
      class UnsupportedMethod < Base
        # called on nothing
        OWN = {
          eval: "Use `public_send(name)` or `instance_eval(source)`, which doesn't see the local variables.",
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
          "Math" => { lgamma: "" },
          "URI" => { open: "Use `Net::HTTP.get(uri)`, which follows no redirects." },
          "OpenSSL::X509::Request" => { "*": CERTIFICATES }, "OpenSSL::X509::CRL" => { "*": CERTIFICATES },
          "OpenSSL::PKCS12" => { "*": CERTIFICATES }, "OpenSSL::PKCS7" => { "*": CERTIFICATES }, "OpenSSL::BN" => { "*": "Use an Integer." },
          "OpenSSL::PKey" => { generate_key: KEYS, generate_parameters: KEYS },
          "OpenSSL::PKey::RSA" => { generate: KEYS }, "OpenSSL::PKey::EC" => { generate: KEYS },
          "ActionController::Live::SSE" => { new: "Its events would arrive together at the end. Use Action Cable." },
        }.freeze
        MSG = "RuBEAM doesn't have `%<what>s`. %<use>s"
        MSG_REFINE = "RuBEAM compiles `refine` only with a `def` for each method, in its body, that a core class doesn't have yet. Use a module's method."
        MSG_EXTENDING = "RuBEAM gives a relation the methods of a module that's named here only: `extending(Totals)`."
        # classes that `refine` can give new methods
        CORE = %w[String Array Hash Integer Float Symbol NilClass Range].freeze

        def on_send(node)
          name = node.method_name
          to = node.receiver
          if name == :extending && extends_unknown?(node) then add_offense(node.loc.selector, message: MSG_EXTENDING)
          elsif to.nil? && name == :refine && node.arguments.one? && node.block_node
            add_offense(node, message: MSG_REFINE) unless only_new_methods?(node)
          elsif to.nil?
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
          return offend(node, "#{const}.new", made(const)) if name == :new && made(const) && !reads?(node)

          use = ON[const]&.values_at(name, :*)&.compact&.first
          offend(node, "#{const}.#{name}", use) if use
        end

        # (`new` reads what it's given, a PEM text; without one, or with a number of bits, it makes one)
        def made(const)
          { "OpenSSL::PKey::RSA" => KEYS, "OpenSSL::PKey::EC" => KEYS, "OpenSSL::X509::Certificate" => CERTIFICATES }[const]
        end

        def reads?(node) = node.arguments? && !node.first_argument.int_type?

        # `posts.extending { … }`, `posts.extending(mod)`
        def extends_unknown?(node) = node.block_node || (node.arguments? && !node.arguments.all?(&:const_type?))

        def only_new_methods?(node)
          name = node.first_argument.source.delete_prefix("::")
          return false unless CORE.include?(name)

          core = Object.const_get(name)
          body = node.block_node.body
          all = body&.begin_type? ? body.children : [body]
          all.all? { |d| d&.def_type? && !core.method_defined?(d.method_name) && !core.private_method_defined?(d.method_name) }
        end

        def offend(node, what, use) = add_offense(node, message: format(MSG, what:, use:).strip)

        # an app's own method of that name
        def defined_here?(name) = processed_source.ast.each_node(:any_def).any? { |d| d.method_name == name }
      end
    end
  end
end
