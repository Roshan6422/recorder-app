"""
VoiceLog HTTPS Server
Generates self-signed SSL certificate and serves the webapp over HTTPS.
This is required for microphone access on mobile browsers.
"""
import os
import ssl
import socket
import datetime
import ipaddress
import http.server
from cryptography import x509
from cryptography.x509.oid import NameOID
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization


def get_local_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(('10.255.255.255', 1))
        ip = s.getsockname()[0]
    except Exception:
        ip = '127.0.0.1'
    finally:
        s.close()
    return ip


def generate_cert(ip_address):
    print(f"[*] Generating SSL certificate for {ip_address}...")
    
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    
    name = x509.Name([
        x509.NameAttribute(NameOID.COMMON_NAME, ip_address),
        x509.NameAttribute(NameOID.ORGANIZATION_NAME, u"VoiceLog Dev"),
    ])
    
    now = datetime.datetime.now(datetime.timezone.utc)
    
    cert = (
        x509.CertificateBuilder()
        .subject_name(name)
        .issuer_name(name)
        .public_key(key.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(now - datetime.timedelta(days=1))
        .not_valid_after(now + datetime.timedelta(days=365))
        .add_extension(
            x509.SubjectAlternativeName([
                x509.DNSName(u"localhost"),
                x509.IPAddress(ipaddress.ip_address(ip_address)),
                x509.IPAddress(ipaddress.ip_address("127.0.0.1")),
            ]),
            critical=False,
        )
        .sign(key, hashes.SHA256())
    )

    key_path = os.path.join(os.path.dirname(__file__), "key.pem")
    cert_path = os.path.join(os.path.dirname(__file__), "cert.pem")

    with open(key_path, "wb") as f:
        f.write(key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.TraditionalOpenSSL,
            encryption_algorithm=serialization.NoEncryption(),
        ))

    with open(cert_path, "wb") as f:
        f.write(cert.public_bytes(serialization.Encoding.PEM))

    print("[+] Certificate generated: cert.pem, key.pem")
    return cert_path, key_path


def main():
    local_ip = get_local_ip()
    port = 8443

    script_dir = os.path.dirname(os.path.abspath(__file__))
    cert_path = os.path.join(script_dir, "cert.pem")
    key_path = os.path.join(script_dir, "key.pem")

    if not os.path.exists(cert_path) or not os.path.exists(key_path):
        cert_path, key_path = generate_cert(local_ip)
    else:
        print("[*] Using existing SSL certificate.")

    os.chdir(script_dir)

    handler = http.server.SimpleHTTPRequestHandler
    handler.extensions_map.update({
        '.js': 'application/javascript',
        '.css': 'text/css',
        '.html': 'text/html',
        '.wasm': 'application/wasm',
    })

    httpd = http.server.HTTPServer(('0.0.0.0', port), handler)

    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(certfile=cert_path, keyfile=key_path)
    httpd.socket = context.wrap_socket(httpd.socket, server_side=True)

    print("")
    print("=" * 60)
    print("  VoiceLog HTTPS Server Running")
    print("=" * 60)
    print(f"  Computer: https://localhost:{port}")
    print(f"  Phone:    https://{local_ip}:{port}")
    print("-" * 60)
    print("  Phone instructions:")
    print("  1. Open the Phone URL in Chrome")
    print("  2. You will see a security warning - tap 'Advanced'")
    print("  3. Then tap 'Proceed to ... (unsafe)'")
    print("  4. This is safe! It just means the cert is self-signed")
    print("  5. Chrome will now allow microphone access!")
    print("=" * 60)
    print("")

    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n[*] Server stopped.")
        httpd.server_close()


if __name__ == '__main__':
    main()
