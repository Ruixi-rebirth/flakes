const assert = require("node:assert/strict");
const { createHash } = require("node:crypto");
const fs = require("node:fs");

const [, , asarModule, archive] = process.argv;
const asar = require(asarModule);
const mainPath = "dist/main-process/main.js";
const { header, headerString, headerSize } = asar.getRawHeader(archive);
const entry = asar.statFile(archive, mainPath);
const main = asar.extractFile(archive, mainPath);
const source = main.toString("utf8");
assert(Buffer.from(source).equals(main), "Expected UTF-8 JavaScript");
assert(!entry.unpacked && entry.integrity.algorithm === "SHA256");

// Keep the payload length and ASAR offsets unchanged. Leave unpacked files
// where Electron expects them and update the patched entry's integrity hashes.
const disabledGpu =
  ',x.app.commandLine.appendSwitch("disable-gpu"),x.app.commandLine.appendSwitch("disable-gpu-compositing"),x.app.disableHardwareAcceleration()';
assert.equal(
  source.split(disabledGpu).length,
  2,
  "Expected exactly one Binance 2.1.0 GPU override",
);
const patched = Buffer.from(
  source.replace(disabledGpu, " ".repeat(disabledGpu.length)),
);
assert.equal(patched.length, main.length);

const digest = (data) => createHash("sha256").update(data).digest("hex");
const { blockSize } = entry.integrity;
assert(Number.isSafeInteger(blockSize) && blockSize > 0);
const blocks = [];
for (let offset = 0; offset < patched.length; offset += blockSize) {
  blocks.push(digest(patched.subarray(offset, offset + blockSize)));
}
header.files.dist.files["main-process"].files["main.js"].integrity = {
  ...entry.integrity,
  hash: digest(patched),
  blocks,
};
const patchedHeader = Buffer.from(JSON.stringify(header));
assert.equal(
  patchedHeader.length,
  Buffer.byteLength(headerString),
  "ASAR header length changed",
);

const fd = fs.openSync(archive, "r+");
try {
  // The outer pickle and the inner pickle's length fields occupy 16 bytes.
  assert.equal(
    fs.writeSync(fd, patchedHeader, 0, patchedHeader.length, 16),
    patchedHeader.length,
  );
  assert.equal(
    fs.writeSync(
      fd,
      patched,
      0,
      patched.length,
      8 + headerSize + Number(entry.offset),
    ),
    patched.length,
  );
} finally {
  fs.closeSync(fd);
}
