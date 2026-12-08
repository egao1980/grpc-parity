(in-package #:grpc-parity)

;;; Peer plumbing lives in parity-harness; this file names grpc's peers.

(defparameter *harness* (ph:make-harness "grpc-parity")
  "GRPC_PARITY_* overrides, peers in peers/.")

(defparameter *peer-root* (ph:harness-root *harness*)
  "Directory containing python/, go/ and tls/.")

(defun peers-enabled-p ()
  (ph:peers-enabled-p *harness*))

(defun python-bin ()
  "GRPC_PARITY_PYTHON, else the first python3 / python that imports grpcio."
  (or (ph:harness-env *harness* "python")
      (loop for cmd in '("python3" "python")
            for bin = (ph:find-program *harness* cmd)
            when (and bin (ph:probe-command (list bin "-c" "import grpc, grpc_tools")))
              return bin)))

(defun python-available-p ()
  (and (peers-enabled-p)
       (python-bin)
       (ph:peer-files-p *harness* "python/server.py" "tls/cert.pem" "tls/key.pem")))

(defun python-client-available-p ()
  (and (python-available-p)
       (ph:peer-files-p *harness* "python/client.py")))

(defun go-bin ()
  "GRPC_PARITY_GO, else go on PATH when `go version` runs."
  (let ((bin (ph:find-program *harness* "go")))
    (when (and bin (or (ph:harness-env *harness* "go")
                       (ph:probe-command (list bin "version"))))
      bin)))

(defun go-available-p ()
  (and (peers-enabled-p)
       (go-bin)
       (ph:peer-files-p *harness* "go/server.go" "go/go.mod"
                        "tls/cert.pem" "tls/key.pem")))

(defun %free-port ()
  (ph:free-port))

(defun %native (relative)
  (uiop:native-namestring (ph:peer-file *harness* relative)))

(defun start-grpcio-server (&key (port (%free-port)))
  "→ (values peer port). Ready once the server prints LISTEN."
  (values (ph:start-peer (list (python-bin) (%native "python/server.py")
                               (princ-to-string port)
                               (%native "tls/cert.pem") (%native "tls/key.pem"))
                         :port port :ready "LISTEN" :timeout 15)
          port))

(defun stop-grpcio-server (peer)
  (ph:stop-peer peer))

(defun start-go-server (&key (port (%free-port)))
  "→ (values peer port). Cold `go run` on macOS/Windows CI exceeds 15s."
  (values (ph:start-peer (list (go-bin) "run" (%native "go/server.go")
                               (princ-to-string port)
                               (%native "tls/cert.pem") (%native "tls/key.pem"))
                         :port port :ready "LISTEN" :timeout 120
                         :directory (%native "go/"))
          port))

(defun stop-go-server (peer)
  (stop-grpcio-server peer))

(defun run-grpcio-client (port)
  "Drive peers/python/client.py against PORT. → T on all OK, and the output."
  (multiple-value-bind (out err code)
      (ph:run-peer (list (python-bin) (%native "python/client.py")
                         (princ-to-string port) (%native "tls/cert.pem")))
    (let ((out (string-trim '(#\Space #\Tab #\Return #\Newline) out))
          (err (string-trim '(#\Space #\Tab #\Return #\Newline) err)))
      (values (zerop code)
              (if (and (not (zerop code)) (plusp (length err)))
                  (format nil "~A~%~A" out err)
                  out)))))
