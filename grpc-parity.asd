(defsystem "grpc-parity"
  :version "0.2.1"
  :description "Interop canary: grpc-backend-http2 vs grpcio and grpc-go (client + Lisp serve)"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "grpc-protocol" "0.2.0")
               (:version "grpc-backend-http2" "0.4.0")
               "http-protocol"
               "http-backend-async"
               "event-backend-libuv"
               "http-server-protocol"
               "http-server-backend-http2"
               "cl-stack-ssl"
               "bordeaux-threads"
               "uiop"
               (:version "parity-harness" "0.1.0")
               (:version "rove" "0.15.1"))
  :properties (:cl-repo (:ci (:with ("dissect" "http2"))))
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "pb")
               (:file "peers")
               (:file "echo")
               (:file "harness")
               (:file "report"))
  :in-order-to ((test-op (test-op "grpc-parity/tests"))))

(defsystem "grpc-parity/tests"
  :depends-on ("grpc-parity" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "grpcio")
               (:file "go")
               (:file "lisp-server"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "grpc-parity tests failed"))))
