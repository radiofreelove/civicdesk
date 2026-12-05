import crypto from "node:crypto";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { Readable } from "node:stream";
import { pipeline } from "node:stream/promises";

const DART_VERSION = "3.14.0";
const DART_SHA256_LINUX = {
  x64: "90f7fd75fe21e16437778df882f280910d9bbd4809c90024f21de82435dded1d",
  arm64: "2bb9a19418ced8d9f5cc9e7faa2dcbbc7dc93882b287b8cd8db859efa191c888",
};

const ROOT = process.cwd();
const EXTRA_ARGS = process.argv.slice(2);

function runOrFail(command, args, env = process.env) {
  const res = spawnSync(command, args, {
    cwd: ROOT,
    stdio: "inherit",
    env,
  });
  if (res.error) {
    throw res.error;
  }
  if (res.status !== 0) {
    process.exit(res.status ?? 1);
  }
}

function hasCommand(command, args = ["--version"]) {
  const res = spawnSync(command, args, { stdio: "ignore" });
  return !res.error && res.status === 0;
}

function makeBinariesExecutable(binDir) {
  if (!fs.existsSync(binDir)) return;
  for (const entry of fs.readdirSync(binDir, { withFileTypes: true })) {
    const full = path.join(binDir, entry.name);
    if (entry.isDirectory()) {
      makeBinariesExecutable(full);
    } else if (entry.isFile()) {
      fs.chmodSync(full, 0o755);
    }
  }
}

async function ensureBootstrappedDartSdk() {
  if (process.platform !== "linux") {
    throw new Error(
      `Dart SDK (${DART_VERSION}) is not on PATH. Install Dart ${DART_VERSION} and re-run npm run build.`
    );
  }
  const arch = process.arch === "arm64" ? "arm64" : process.arch === "x64" ? "x64" : null;
  if (!arch || !DART_SHA256_LINUX[arch]) {
    throw new Error(`Unsupported Linux architecture for auto-bootstrapping Dart: ${process.arch}`);
  }

  const sdkBaseDir = path.join(ROOT, ".dart_tool", "sdk", DART_VERSION);
  const dartBin = path.join(sdkBaseDir, "dart-sdk", "bin", "dart");
  if (fs.existsSync(dartBin)) {
    return dartBin;
  }

  const expectedSha = DART_SHA256_LINUX[arch];
  const archiveName = `dartsdk-linux-${arch}-release.zip`;
  const archiveUrl = `https://storage.googleapis.com/dart-archive/channels/stable/release/${DART_VERSION}/sdk/${archiveName}`;
  const tmpDir = path.join(ROOT, ".dart_tool", "sdk", `.tmp-${DART_VERSION}-${process.pid}`);
  const zipPath = path.join(tmpDir, archiveName);

  fs.mkdirSync(tmpDir, { recursive: true });
  console.log(`Dart SDK not found on PATH; downloading official Dart ${DART_VERSION} (${arch})...`);

  try {
    const response = await fetch(archiveUrl);
    if (!response.ok || !response.body) {
      throw new Error(`Failed to download ${archiveUrl}: HTTP ${response.status}`);
    }

    const hash = crypto.createHash("sha256");
    const outStream = fs.createWriteStream(zipPath);
    const bodyStream = Readable.fromWeb(response.body);
    bodyStream.on("data", (chunk) => hash.update(chunk));
    await pipeline(bodyStream, outStream);

    const actualSha = hash.digest("hex");
    if (actualSha !== expectedSha) {
      throw new Error(
        `SHA-256 mismatch for ${archiveName}: expected ${expectedSha}, got ${actualSha}`
      );
    }

    fs.mkdirSync(sdkBaseDir, { recursive: true });
    if (hasCommand("unzip", ["-v"])) {
      runOrFail("unzip", ["-q", "-o", zipPath, "-d", sdkBaseDir]);
    } else if (hasCommand("python3", ["--version"])) {
      runOrFail("python3", ["-m", "zipfile", "-e", zipPath, sdkBaseDir]);
    } else {
      throw new Error("Neither unzip nor python3 is available to extract Dart SDK archive.");
    }

    makeBinariesExecutable(path.join(sdkBaseDir, "dart-sdk", "bin"));
    if (!fs.existsSync(dartBin)) {
      throw new Error(`Expected Dart binary missing after extraction: ${dartBin}`);
    }
    console.log(`Verified & extracted Dart ${DART_VERSION} SDK (SHA-256 ${actualSha.slice(0, 12)}).`);
    return dartBin;
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
}

async function main() {
  const dartBin = hasCommand("dart") ? "dart" : await ensureBootstrappedDartSdk();
  const bootstrapped = dartBin !== "dart";
  const env = bootstrapped
    ? {
        ...process.env,
        PATH: `${path.dirname(dartBin)}${path.delimiter}${process.env.PATH ?? ""}`,
        PUB_CACHE: process.env.PUB_CACHE || path.join(ROOT, ".dart_tool", "pub-cache"),
      }
    : process.env;

  const pkgConfigPath = path.join(ROOT, ".dart_tool", "package_config.json");
  if (bootstrapped || !fs.existsSync(pkgConfigPath)) {
    runOrFail(dartBin, ["pub", "get"], env);
  }

  const esbuildBin = path.join(ROOT, "node_modules", ".bin", "esbuild");
  if (!fs.existsSync(esbuildBin)) {
    throw new Error("esbuild binary missing at node_modules/.bin/esbuild; run npm ci first.");
  }
  const outBundle = path.join(ROOT, ".dart_tool", "civicdesk", "vault-packet.js");
  fs.mkdirSync(path.dirname(outBundle), { recursive: true });
  runOrFail(esbuildBin, [
    "src/client/vault_packet.ts",
    "--bundle",
    "--format=esm",
    "--target=es2022",
    "--minify",
    `--outfile=${outBundle}`,
  ]);
  if (!fs.existsSync(outBundle) || fs.statSync(outBundle).size === 0) {
    throw new Error(`vault-packet.js bundle missing or empty at ${outBundle}`);
  }

  runOrFail(dartBin, ["run", "packages/civicdesk_compiler/bin/build.dart", ...EXTRA_ARGS], env);
}

main().catch((err) => {
  console.error(err instanceof Error ? err.message : String(err));
  process.exit(1);
});
