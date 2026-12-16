import unittest

from tool.package_android import verify_certificate


class CertificateOutputTest(unittest.TestCase):
    digest = "fe925943ee54858ffe88fe67ac1a856fdf6b204c88c90ad7c30f5817e632ffff"

    def test_build_tools_37_actual_label(self):
        verify_certificate(f"V3.0 Signer: certificate SHA-256 digest: {self.digest}\n", self.digest)

    def test_legacy_and_sdk_range_labels(self):
        for label in ("Signer #1", "Signer (minSdkVersion=24, maxSdkVersion=32)"):
            verify_certificate(f"{label} certificate SHA-256 digest: {self.digest}\n", self.digest)

    def test_repeated_schemes_with_the_same_certificate(self):
        verify_certificate(
            f"V2 Signer: certificate SHA-256 digest: {self.digest}\n"
            f"V3.0 Signer: certificate SHA-256 digest: {self.digest.upper()}\n",
            self.digest,
        )

    def test_rejects_an_extra_or_wrong_signing_certificate(self):
        for output in (
            f"Signer #1 certificate SHA-256 digest: {'a' * 64}\n",
            f"Signer #1 certificate SHA-256 digest: {self.digest}\nSigner #2 certificate SHA-256 digest: {'a' * 64}\n",
            f"Signer #1 public key SHA-256 digest: {self.digest}\n",
            "No certificate output",
        ):
            with self.assertRaises(ValueError):
                verify_certificate(output, self.digest)


if __name__ == "__main__":
    unittest.main()
