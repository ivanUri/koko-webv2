// Optional diagnostic report. Lighthouse is a CI tool, not a server dependency.
import { spawn } from "node:child_process";
import { mkdir, readFile } from "node:fs/promises";
import { setTimeout as sleep } from "node:timers/promises";

const port = 18083;
const origin = `http://127.0.0.1:${port}`;
const server = spawn("zig-out/bin/koko-web", [String(port)], { stdio: ["ignore", "inherit", "pipe"] });
let serverLog = "";
server.stderr.on("data", chunk => { serverLog += chunk; process.stderr.write(chunk); });
let startError;
server.on("error", error => { startError = error; });
try {
    let ready = false;
    for (let i = 0; i < 100; i++) {
        if (startError) throw startError;
        // Never test another process that holds this port.
        if (serverLog.includes(origin)) try {
            if ((await fetch(origin + "/health", { signal: AbortSignal.timeout(1000) })).ok) { ready = true; break; }
        } catch {}
        await sleep(100);
    }
    if (!ready) throw new Error("Lighthouse server failed to start");
    await mkdir("lighthouse-reports", { recursive: true });
    const version = "13.8.0";
    let failed = false;
    for (const [name, path] of [["home", "/"], ["docs", "/docs"]]) {
        const output = `lighthouse-reports/${name}.json`;
        const child = spawn("npx", ["--yes", `lighthouse@${version}`, origin + path,
            "--only-categories=seo,accessibility,agentic-browsing", "--output=json",
            `--output-path=${output}`, "--chrome-flags=--headless --no-sandbox --disable-dev-shm-usage", "--quiet"],
        { stdio: "inherit", env: { ...process.env, CHROME_PATH: process.env.CHROME_BIN || process.env.CHROME_PATH || "google-chrome" } });
        const code = await new Promise((resolve, reject) => {
            child.once("error", reject);
            child.once("exit", resolve);
        });
        if (code !== 0) throw new Error(`Lighthouse exited ${code} for ${path}`);
        const result = JSON.parse(await readFile(output, "utf8"));
        for (const id of ["is-crawlable", "robots-txt", "llms-txt", "ard-schema", "agent-accessibility-tree"]) {
            const audit = result.audits[id];
            console.log(path, id, audit?.score, audit?.errorMessage || audit?.displayValue || "");
            if (!audit || audit.score !== 1) failed = true;
        }
    }
    if (failed) process.exitCode = 1;
} finally {
    server.kill("SIGTERM");
}
