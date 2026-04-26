import { createServer } from 'node:http';

const PORT = Number.parseInt(process.env.PORT ?? '8787', 10);
const OPENAI_API_KEY = (process.env.OPENAI_API_KEY ?? '').trim();
const OPENAI_MODEL = (process.env.OPENAI_MODEL ?? 'gpt-4o-mini').trim();
const OPENAI_CHAT_COMPLETIONS_URL =
  process.env.OPENAI_CHAT_COMPLETIONS_URL ?? 'https://api.openai.com/v1/chat/completions';

function sendJson(response, statusCode, payload) {
  response.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  response.end(JSON.stringify(payload));
}

function readJson(request) {
  return new Promise((resolve, reject) => {
    let body = '';
    request.setEncoding('utf8');
    request.on('data', (chunk) => {
      body += chunk;
      if (body.length > 1_000_000) {
        reject(new Error('Request body too large.'));
        request.destroy();
      }
    });
    request.on('end', () => {
      if (!body.trim()) {
        resolve({});
        return;
      }
      try {
        resolve(JSON.parse(body));
      } catch {
        reject(new Error('Invalid JSON payload.'));
      }
    });
    request.on('error', reject);
  });
}

function extractTranslatedText(upstreamPayload) {
  const content = upstreamPayload?.choices?.[0]?.message?.content;
  if (typeof content === 'string') {
    return content;
  }

  if (Array.isArray(content)) {
    return content
      .map((part) => (part?.type === 'text' ? part.text ?? '' : ''))
      .join('');
  }

  return '';
}

createServer(async (request, response) => {
  try {
    if (request.method === 'GET' && request.url === '/healthz') {
      sendJson(response, 200, { ok: true });
      return;
    }

    if (request.method !== 'POST' || request.url !== '/api/v1/chat/completions') {
      sendJson(response, 404, { error: 'Not found' });
      return;
    }

    if (!OPENAI_API_KEY) {
      sendJson(response, 500, { error: 'OPENAI_API_KEY is not configured.' });
      return;
    }

    const payload = await readJson(request);
    const messages = Array.isArray(payload.messages) ? payload.messages : [];

    if (!messages.length) {
      sendJson(response, 400, { error: 'messages is required.' });
      return;
    }

    const upstreamResponse = await fetch(OPENAI_CHAT_COMPLETIONS_URL, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${OPENAI_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: payload.model || OPENAI_MODEL,
        messages,
        temperature: payload.temperature ?? 0,
        top_p: payload.top_p ?? 1,
      }),
    });

    const upstreamBody = await upstreamResponse.json().catch(() => ({}));

    if (!upstreamResponse.ok) {
      sendJson(response, upstreamResponse.status, {
        error: upstreamBody.error?.message ?? 'OpenAI request failed.',
      });
      return;
    }

    const translatedText = extractTranslatedText(upstreamBody);
    sendJson(response, 200, {
      id: upstreamBody.id ?? `chatcmpl_${Date.now()}`,
      object: 'chat.completion',
      created: upstreamBody.created ?? Math.floor(Date.now() / 1000),
      model: upstreamBody.model ?? payload.model ?? OPENAI_MODEL,
      choices: [
        {
          index: 0,
          message: {
            role: 'assistant',
            content: translatedText,
          },
          finish_reason: 'stop',
        },
      ],
      usage: upstreamBody.usage,
    });
  } catch (error) {
    sendJson(response, 500, {
      error: error instanceof Error ? error.message : 'Unexpected proxy error.',
    });
  }
}).listen(PORT, () => {
  console.log(`Translation proxy listening on port ${PORT}`);
});