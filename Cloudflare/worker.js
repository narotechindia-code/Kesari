/**
 * KESARI - Cloudflare Worker AI Proxy (Dual SHA-256 Key Verified + Live NVIDIA + Vision + SSE)
 * Developed by NaroTech India (https://narotech.in)
 *
 * Required Secrets:
 * - KESARI_KEY_A (App dual-key SHA-256 auth)
 * - KESARI_KEY_B (App dual-key SHA-256 auth)
 * - NVIDIA_API (fast text chat & VL vision)
 *
 * Optional Secrets:
 * - GEMINI_API (fallback for vision/documents)
 * - SERPER_API (real-time Indian web search)
 */

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers":
    "Content-Type, Authorization, X-Thinking-Mode, X-Language, X-Kesari-Key-A, X-Kesari-Ts, X-Kesari-Signature",
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "strict-origin-when-cross-origin",
  "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
};

const SSE_HEADERS = {
  ...CORS_HEADERS,
  "Content-Type": "text/event-stream; charset=utf-8",
  "Cache-Control": "no-cache, no-transform",
  "Connection": "keep-alive",
};

const MAX_SKEW_MS = 5 * 60 * 1000; // 5-minute replay protection window

const TEXT_MODELS_FAST = [
  "nvidia/nemotron-3.5-lightning-30b-a3b",
  "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning",
  "nvidia/nemotron-3.5-super-vl-120b-a12b",
];

const TEXT_MODELS_DEEP = [
  "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning",
  "nvidia/nemotron-3.5-lightning-30b-a3b",
  "nvidia/nemotron-3.5-super-vl-120b-a12b",
];

const VISION_MODELS = [
  "nvidia/nemotron-3.5-super-vl-120b-a12b",
  "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning",
];

async function sha256Hex(text) {
  const bytes = new TextEncoder().encode(text);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function timingSafeEqual(a, b) {
  if (typeof a !== "string" || typeof b !== "string" || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

async function verifyDualSha256Auth(request, rawBody, env) {
  const keyA = (env.KESARI_KEY_A || "").trim();
  const keyB = (env.KESARI_KEY_B || "").trim();
  if (!keyA || !keyB) {
    return { ok: false, status: 500, reason: "Worker security keys not configured." };
  }

  const providedKeyAHash = (request.headers.get("X-Kesari-Key-A") || "").trim().toLowerCase();
  const providedTs = (request.headers.get("X-Kesari-Ts") || "").trim();
  const providedSig = (request.headers.get("X-Kesari-Signature") || "").trim().toLowerCase();

  if (!providedKeyAHash || !providedTs || !providedSig) {
    return { ok: false, status: 401, reason: "Unauthorized: Missing dual-key SHA-256 credentials." };
  }

  const tsNum = Number(providedTs);
  if (!Number.isFinite(tsNum) || Math.abs(Date.now() - tsNum) > MAX_SKEW_MS) {
    return { ok: false, status: 401, reason: "Unauthorized: Expired or invalid timestamp." };
  }

  const expectedKeyAHash = await sha256Hex(keyA);
  if (!timingSafeEqual(providedKeyAHash, expectedKeyAHash)) {
    return { ok: false, status: 401, reason: "Unauthorized: Invalid Key A." };
  }

  const expectedSig = await sha256Hex(`${keyA}:${keyB}:${providedTs}:${rawBody}`);
  if (!timingSafeEqual(providedSig, expectedSig)) {
    return { ok: false, status: 401, reason: "Unauthorized: Invalid SHA-256 signature." };
  }

  return { ok: true };
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { headers: CORS_HEADERS, status: 204 });
    }

    const url = new URL(request.url);

    try {
      if (request.method === "GET" && url.pathname === "/health") {
        return new Response(
          JSON.stringify({
            status: "ok",
            streaming: true,
            vision: true,
            auth: "dual-sha256",
            version: "5.0",
            service: "KESARI Cloudflare Worker",
            developer: "NaroTech India",
            hasKeyA: Boolean(env.KESARI_KEY_A),
            hasKeyB: Boolean(env.KESARI_KEY_B),
            hasNvidiaKey: Boolean(env.NVIDIA_API),
            hasGeminiKey: Boolean(env.GEMINI_API),
            hasSerperKey: Boolean(env.SERPER_API),
          }),
          { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 200 }
        );
      }

      if (request.method !== "POST") {
        return new Response(JSON.stringify({ error: "Method not allowed" }), {
          headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
          status: 405,
        });
      }

      const rawBody = await request.text();

      // Strictly enforce dual-key SHA-256 verification before any AI work
      const auth = await verifyDualSha256Auth(request, rawBody, env);
      if (!auth.ok) {
        return new Response(JSON.stringify({ error: auth.reason }), {
          headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
          status: auth.status,
        });
      }

      const body = JSON.parse(rawBody);
      const action = body.action || "chat";

      if (
        action === "vision" ||
        action === "document" ||
        (Array.isArray(body.attachments) && body.attachments.length > 0)
      ) {
        return await handleVision(body, env);
      }
      return await handleChat(body, env);
    } catch (err) {
      return new Response(JSON.stringify({ error: err.message || "Internal server error" }), {
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
        status: 500,
      });
    }
  },
};

async function fetchWithTimeout(url, options, timeoutMs = 14000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

async function performWebSearch(query, apiKey) {
  if (!apiKey || !query) return [];
  try {
    const res = await fetchWithTimeout(
      "https://google.serper.dev/search",
      {
        method: "POST",
        headers: { "X-API-KEY": apiKey, "Content-Type": "application/json" },
        body: JSON.stringify({ q: query, gl: "in", num: 5 }),
      },
      4500
    );
    if (!res.ok) return [];
    const data = await res.json();
    return (data.organic || []).slice(0, 5).map((item) => ({
      title: item.title || "",
      snippet: item.snippet || "",
      link: item.link || "",
    }));
  } catch {
    return [];
  }
}

function buildSystemPrompt(body) {
  const { language, languageCode, thinkingMode, profileContext, emojiUsage, aiCharacter } = body;
  const targetLang = (language || "English").trim();

  let systemPrompt =
    "You are KESARI, a warm, intelligent Indian AI assistant created by NaroTech India (https://narotech.in). Use clean Markdown when helpful.";

  if (aiCharacter && typeof aiCharacter === "string" && aiCharacter.trim()) {
    systemPrompt += ` Persona: ${aiCharacter.trim()}.`;
  }
  if (emojiUsage === false) {
    systemPrompt += " Do not use emojis.";
  }

  if (targetLang.toLowerCase() !== "english") {
    systemPrompt += ` CRITICAL LANGUAGE RULE: Write your ENTIRE response strictly in ${targetLang}${languageCode ? ` (ISO: ${languageCode})` : ""} using the authentic native script of ${targetLang}. Do NOT reply in English.`;
  } else {
    systemPrompt += " Reply in clear English.";
  }

  if (thinkingMode === "Fast") {
    systemPrompt += " Keep answers crisp, direct, and concise.";
  } else if (thinkingMode === "High") {
    systemPrompt += " Think carefully step-by-step and provide a thorough answer.";
  } else {
    systemPrompt += " Give clear, balanced, well-structured answers.";
  }

  if (profileContext && typeof profileContext === "object") {
    const compact = {};
    for (const [k, v] of Object.entries(profileContext)) {
      if (v !== null && v !== undefined && String(v).trim() !== "") compact[k] = v;
    }
    if (Object.keys(compact).length > 0) {
      systemPrompt += ` User context: ${JSON.stringify(compact)}.`;
    }
  }
  return systemPrompt;
}

async function handleChat(body, env) {
  if (!env.NVIDIA_API) {
    return new Response(
      JSON.stringify({ error: "NVIDIA_API secret is not configured in Cloudflare Worker." }),
      { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 500 }
    );
  }

  const { messages, webSearch, stream: wantsStream = true, thinkingMode, language } = body;
  const targetLang = (language || "English").trim();
  const systemPrompt = buildSystemPrompt(body);
  const recentMessages = Array.isArray(messages)
    ? messages.slice(-16).map((m) => ({ role: m.role, content: String(m.content || "") }))
    : [];

  let searchCitations = [];
  if (webSearch && recentMessages.length > 0) {
    const lastUserMsg = [...recentMessages].reverse().find((m) => m.role === "user");
    if (lastUserMsg && lastUserMsg.content) {
      searchCitations = await performWebSearch(lastUserMsg.content, env.SERPER_API);
      if (searchCitations.length > 0) {
        const searchContext = searchCitations
          .map((r, i) => `[${i + 1}] ${r.title}\nURL: ${r.link}\nSnippet: ${r.snippet}`)
          .join("\n\n");
        const idx = recentMessages.lastIndexOf(lastUserMsg);
        recentMessages[idx] = {
          role: "user",
          content: `${lastUserMsg.content}\n\n--- LIVE WEB SEARCH RESULTS (INDIA) ---\n${searchContext}\n\nSynthesize accurately and cite inline like [1], [2].`,
        };
      }
    }
  }

  if (targetLang.toLowerCase() !== "english" && recentMessages.length > 0) {
    const lastUserIdx = recentMessages.map((m) => m.role).lastIndexOf("user");
    if (lastUserIdx !== -1) {
      recentMessages[lastUserIdx] = {
        role: "user",
        content: `${recentMessages[lastUserIdx].content}\n\n(Respond strictly in ${targetLang} native script.)`,
      };
    }
  }

  const finalMessages = [{ role: "system", content: systemPrompt }, ...recentMessages];
  const maxTokens = thinkingMode === "Fast" ? 1024 : thinkingMode === "High" ? 3072 : 2048;
  const models = thinkingMode === "High" ? TEXT_MODELS_DEEP : TEXT_MODELS_FAST;
  const errors = [];

  for (const modelName of models) {
    try {
      const upstream = await fetchWithTimeout(
        "https://integrate.api.nvidia.com/v1/chat/completions",
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${env.NVIDIA_API}`,
          },
          body: JSON.stringify({
            model: modelName,
            messages: finalMessages,
            temperature: thinkingMode === "Fast" ? 0.5 : 0.6,
            top_p: 0.9,
            max_tokens: maxTokens,
            stream: Boolean(wantsStream),
            chat_template_kwargs: {
              enable_thinking: thinkingMode === "High",
            },
          }),
        },
        wantsStream ? 14000 : 20000
      );

      if (!upstream.ok) {
        errors.push(`${modelName}:${upstream.status}`);
        continue;
      }

      if (wantsStream && upstream.body) {
        const encoder = new TextEncoder();
        const { readable, writable } = new TransformStream();
        const writer = writable.getWriter();
        (async () => {
          try {
            if (searchCitations.length > 0) {
              await writer.write(
                encoder.encode(`data: ${JSON.stringify({ citations: searchCitations })}\n\n`)
              );
            }
            const reader = upstream.body.getReader();
            while (true) {
              const { value, done } = await reader.read();
              if (done) break;
              await writer.write(value);
            }
          } finally {
            await writer.close();
          }
        })();
        return new Response(readable, { headers: SSE_HEADERS, status: 200 });
      }

      const data = await upstream.json();
      const msg = data.choices?.[0]?.message;
      const text = (msg?.content || "").trim();
      return new Response(
        JSON.stringify({ text, citations: searchCitations, modelUsed: modelName }),
        { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 200 }
      );
    } catch (e) {
      errors.push(`${modelName}:${e.message || "timeout"}`);
    }
  }

  return new Response(
    JSON.stringify({
      error: "AI models are temporarily busy. Please try again in a moment.",
      details: errors,
    }),
    { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 502 }
  );
}

async function handleVision(body, env) {
  const { prompt, attachments, language } = body;
  const targetLang = (language || "English").trim();
  const langInstruction =
    targetLang.toLowerCase() !== "english"
      ? ` Respond strictly in ${targetLang} native script.`
      : "";

  const userParts = [
    { type: "text", text: (prompt || "Analyze the attached image or document carefully.") + langInstruction },
  ];

  const geminiParts = [
    { text: (prompt || "Analyze the attached image or document carefully.") + langInstruction },
  ];

  if (Array.isArray(attachments)) {
    for (const att of attachments) {
      if (att.mimeType && att.base64Data) {
        if (att.mimeType.startsWith("image/")) {
          userParts.push({
            type: "image_url",
            image_url: { url: `data:${att.mimeType};base64,${att.base64Data}` },
          });
        }
        geminiParts.push({
          inline_data: { mime_type: att.mimeType, data: att.base64Data },
        });
      } else if (att.textContext) {
        const docText = `[Attached Document: ${att.fileName || "File"}]\n${att.textContext}`;
        userParts.push({ type: "text", text: docText });
        geminiParts.push({ text: docText });
      }
    }
  }

  const errors = [];

  if (env.NVIDIA_API) {
    for (const model of VISION_MODELS) {
      try {
        const res = await fetchWithTimeout(
          "https://integrate.api.nvidia.com/v1/chat/completions",
          {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              Authorization: `Bearer ${env.NVIDIA_API}`,
            },
            body: JSON.stringify({
              model,
              messages: [{ role: "user", content: userParts }],
              max_tokens: 1024,
              stream: false,
            }),
          },
          22000
        );
        if (!res.ok) {
          errors.push(`${model}:${res.status}`);
          continue;
        }
        const data = await res.json();
        const msg = data.choices?.[0]?.message;
        const text = (msg?.content || "").trim() || "No response generated.";
        return new Response(
          JSON.stringify({ text, provider: model }),
          { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 200 }
        );
      } catch (e) {
        errors.push(`${model}:${e.message || "timeout"}`);
      }
    }
  }

  if (env.GEMINI_API) {
    for (const model of ["gemini-2.5-flash", "gemini-2.0-flash"]) {
      try {
        const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${env.GEMINI_API}`;
        const response = await fetchWithTimeout(
          endpoint,
          {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ contents: [{ parts: geminiParts }] }),
          },
          20000
        );
        if (!response.ok) {
          errors.push(`${model}:${response.status}`);
          continue;
        }
        const data = await response.json();
        const text =
          data.candidates?.[0]?.content?.parts?.[0]?.text || "No response generated.";
        return new Response(
          JSON.stringify({ text, provider: model }),
          { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 200 }
        );
      } catch (e) {
        errors.push(`${model}:${e.message || "err"}`);
      }
    }
  }

  return new Response(
    JSON.stringify({ error: "Vision service is temporarily busy. Please try again.", details: errors }),
    { headers: { ...CORS_HEADERS, "Content-Type": "application/json" }, status: 502 }
  );
}
