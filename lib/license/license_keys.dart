/// Hanna Mobile POS — license verify karne wali PUBLIC key (Ed25519, base64).
///
/// Is se sirf license CHECK hota hai; naya license sirf developer ki PRIVATE key se banta hai
/// (tools/license/hanna_license.js ya .py). Private key kabhi repo / app mein na daalein.
/// Hanna Mobile POS ki apni key (Shoe / Bakery / Cloth wali se alag) — doosri app ka license yahan nahi chalta.
/// Key badli to pehle diye gaye saare license bekaar ho jayenge.
const licensePublicKeyB64 = 'buuKbHEQGvqf027mLKHCTm3M2oRwDVRbWfURrRMNLo4=';

/// License key ka shuru (format version).
const licensePrefix = 'HCL1';
