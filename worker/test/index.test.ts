import { describe, expect, it, vi, afterEach } from "vitest";
import worker, { sanitizeCheckResult } from "../src/index";

afterEach(() => {
  vi.restoreAllMocks();
});

describe("Semippu Worker /api/check", () => {
  it("rejects non-POST methods with 405", async () => {
    const req = new Request("https://semippu.test/api/check", { method: "GET" });
    const resp = await worker.fetch(req, {});
    expect(resp.status).toBe(405);
  });

  it("rejects empty or oversized maskedMessage", async () => {
    const emptyReq = new Request("https://semippu.test/api/check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ maskedMessage: "   " }),
    });
    expect((await worker.fetch(emptyReq, {})).status).toBe(400);

    const bigReq = new Request("https://semippu.test/api/check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ maskedMessage: "a".repeat(2005) }),
    });
    expect((await worker.fetch(bigReq, {})).status).toBe(413);
  });

  it("returns 503 when GROQ_API_KEY or GROQ_MODEL is missing", async () => {
    const req = new Request("https://semippu.test/api/check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ maskedMessage: "Verify at bit.ly/demo" }),
    });
    const resp = await worker.fetch(req, {});
    expect(resp.status).toBe(503);
  });

  it("sanitizes any accidental 'safe' verdict from model output", () => {
    const result = sanitizeCheckResult({
      riskLevel: "safe",
      reasons: ["Looks completely safe to me"],
      highlightedPhrases: [],
      nextSteps: [],
    });
    expect(result.riskLevel).toBe("no_obvious_flags");
    expect(result.riskLevel).not.toBe("safe");
    expect(result.reasons[0].toLowerCase()).not.toContain("safe");
  });

  it("calls Groq using env model & key, adds 1930 guidance on high warning, and logs nothing", async () => {
    const logSpy = vi.spyOn(console, "log").mockImplementation(() => {});
    const fetchSpy = vi.spyOn(globalThis, "fetch").mockResolvedValue(
      new Response(
        JSON.stringify({
          choices: [
            {
              message: {
                content: JSON.stringify({
                  riskLevel: "high_warning",
                  reasons: ["Urgency plus OTP request"],
                  highlightedPhrases: ["Share OTP"],
                  nextSteps: ["Do not reply."],
                }),
              },
            },
          ],
        }),
        { status: 200, headers: { "content-type": "application/json" } }
      )
    );

    const secretMarker = "SENSITIVE_MARKER_TEXT";
    const req = new Request("https://semippu.test/api/check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ maskedMessage: `${secretMarker} Share OTP` }),
    });

    const resp = await worker.fetch(req, {
      GROQ_API_KEY: "test-key",
      GROQ_MODEL: "test-model-id",
    });
    expect(resp.status).toBe(200);
    const data = (await resp.json()) as {
      riskLevel: string;
      nextSteps: string[];
    };
    expect(data.riskLevel).toBe("high_warning");
    expect(data.nextSteps.join(" ")).toContain("1930");
    expect(fetchSpy).toHaveBeenCalledTimes(1);
    expect(logSpy).not.toHaveBeenCalled();
  });

  it("sends reasoning_format=hidden and reasoning_effort=none for qwen/qwen3.8-27b and strips stray <think>", async () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch").mockResolvedValue(
      new Response(
        JSON.stringify({
          choices: [
            {
              message: {
                content:
                  '<think>internal reasoning</think>{"riskLevel":"caution","reasons":["Shortened URL"],"highlightedPhrases":["bit.ly/x"],"nextSteps":["Verify via official app."]}',
              },
            },
          ],
        }),
        { status: 200, headers: { "content-type": "application/json" } }
      )
    );

    const req = new Request("https://semippu.test/api/check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ maskedMessage: "Check bit.ly/x" }),
    });

    const resp = await worker.fetch(req, {
      GROQ_API_KEY: "test-key",
      GROQ_MODEL: "qwen/qwen3.8-27b",
    });
    expect(resp.status).toBe(200);
    const data = (await resp.json()) as { riskLevel: string };
    expect(data.riskLevel).toBe("caution");

    const sentBody = JSON.parse(
      (fetchSpy.mock.calls[0][1] as RequestInit).body as string
    ) as Record<string, unknown>;
    expect(sentBody.model).toBe("qwen/qwen3.8-27b");
    expect(sentBody.max_completion_tokens).toBe(700);
    expect(sentBody.max_tokens).toBeUndefined();
    expect(sentBody.reasoning_format).toBe("hidden");
    expect(sentBody.reasoning_effort).toBe("none");
    expect(sentBody.include_reasoning).toBeUndefined();
  });

  it("sends include_reasoning=false and omits reasoning_format for openai/gpt-oss-120b", async () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch").mockResolvedValue(
      new Response(
        JSON.stringify({
          choices: [
            {
              message: {
                content: JSON.stringify({
                  riskLevel: "no_obvious_flags",
                  reasons: [],
                  highlightedPhrases: [],
                  nextSteps: ["Verify independently."],
                }),
              },
            },
          ],
        }),
        { status: 200, headers: { "content-type": "application/json" } }
      )
    );

    const req = new Request("https://semippu.test/api/check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ maskedMessage: "Dinner at 8pm" }),
    });

    const resp = await worker.fetch(req, {
      GROQ_API_KEY: "test-key",
      GROQ_MODEL: "openai/gpt-oss-120b",
    });
    expect(resp.status).toBe(200);

    const sentBody = JSON.parse(
      (fetchSpy.mock.calls[0][1] as RequestInit).body as string
    ) as Record<string, unknown>;
    expect(sentBody.model).toBe("openai/gpt-oss-120b");
    expect(sentBody.max_completion_tokens).toBe(700);
    expect(sentBody.max_tokens).toBeUndefined();
    expect(sentBody.include_reasoning).toBe(false);
    expect(sentBody.reasoning_format).toBeUndefined();
    expect(sentBody.reasoning_effort).toBeUndefined();
  });
});
