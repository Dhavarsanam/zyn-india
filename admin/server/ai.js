// ZYN Admin AI — runs on the server (Vite dev server or server/ai-server.js),
// never in the browser, so the Anthropic API key stays private.
//
// Key: ANTHROPIC_API_KEY in admin/.env (or any credential the Anthropic SDK
// finds on this machine, e.g. an `ant auth login` profile).

import Anthropic from '@anthropic-ai/sdk';
import { betaZodOutputFormat } from '@anthropic-ai/sdk/helpers/beta/zod';
import { z } from 'zod';

const MODEL = 'claude-opus-5-5';
// If a safety check declines a request, the API retries it on Anthropic's
// recommended fallback model instead of failing.
const BETAS = ['server-side-fallback-2026-07-01'];

const ZYN = `ZYN is an OLX-style marketplace app in Tamil Nadu, India, for used cars, bikes, phones, electronics and land/plots, with English and Tamil (தமிழ்).
- Individuals (and owners, for land) post ads from the app. Dealers, agents and builders are business accounts the ZYN team adds and verifies; verified ones show "Verified dealer".
- Cars and bikes can be rented per day or month; land can be rented per month or year. Phones and electronics are sale only.
- Subscribers can see sellers' phone numbers; free users contact sellers by chat.
- Prices are in Indian rupees (₹, lakh = 1,00,000, crore = 1,00,00,000). Land prices go with area (sq ft, cents, grounds, acres) and approvals (DTCP, CMDA, Panchayat).
You help the ZYN admin team moderate ads, reports, chats and dealers. Be practical and specific to the data given. Common scams here: asking for advance payment or UPI transfer before showing the item, courier/delivery charges, prices far below market, fake documents, unapproved land sold as approved.`;

let client;
function getClient() {
  client ??= new Anthropic();
  return client;
}

async function structured(schema, instructions, data, effort = 'medium') {
  const res = await getClient().beta.messages.parse({
    model: MODEL,
    max_tokens: 16000,
    betas: BETAS,
    fallbacks: 'default',
    output_config: { effort, format: betaZodOutputFormat(schema) },
    system: ZYN,
    messages: [{ role: 'user', content: `${instructions}\n\n<data>\n${JSON.stringify(data, null, 1)}\n</data>` }],
  });
  if (res.stop_reason === 'refusal') throw new AiError(422, 'The AI declined this request.');
  if (!res.parsed_output) throw new AiError(502, 'The AI reply could not be read. Try again.');
  return res.parsed_output;
}

// ---------------------------------------------------------------- tasks

const level = z.enum(['low', 'medium', 'high']);

const tasks = {
  'review-listing': ({ listing, similar }) =>
    structured(
      z.object({
        verdict: z.enum(['approve', 'needs_changes', 'reject']),
        risk: level,
        summary: z.string(),
        issues: z.array(z.string()),
        price_check: z.string(),
        suggested_title: z.string(),
      }),
      `Review this ad before it goes live. Check the price against the similar live ads, the details for the category, the title and description, and any scam signs. Give a verdict, a risk level, a one-or-two sentence summary, the concrete issues (empty if none), a short price check, and a better title only if the current one is unclear (else an empty string, max 70 characters).`,
      { listing, similar },
    ),

  'report-advice': ({ report, listing, otherReports, sellerAds, chats }) =>
    structured(
      z.object({
        action: z.enum(['dismiss', 'remove', 'block']),
        confidence: level,
        reason: z.string(),
        message_to_seller: z.string(),
      }),
      `A buyer reported this ad. Recommend one action: "dismiss" (ad is fine), "remove" (hide this ad), or "block" (block the seller and hide all their ads — only for clear fraud or repeated abuse). Explain why in two or three sentences, and write a short, polite message to the seller about the decision (empty if dismissed).`,
      { report, listing, otherReports, sellerAds, chats },
    ),

  'change-review': (request) =>
    structured(
      z.object({ recommendation: z.enum(['approve', 'reject']), risk: level, reason: z.string() }),
      `A user or dealer asked for this change (or posted this new ad / document), and it waits for the admin's approval. Say whether to approve or reject it, the risk, and why in one or two sentences. Watch for bait prices, phone numbers in ad text, attempts to take over an account through a number change, and business details that don't match.`,
      request,
      'low',
    ),

  'chat-scan': ({ chat }) =>
    structured(
      z.object({ risk: level, signals: z.array(z.string()), advice: z.string() }),
      `Check this buyer-seller chat for fraud or abuse. List the specific warning signs you see (empty if none) and what the admin should do.`,
      { chat },
      'low',
    ),

  'dealer-check': ({ dealer, ads, reviews, reports, kycDocuments }) =>
    structured(
      z.object({
        recommendation: z.enum(['verify', 'ask_for_documents', 'do_not_verify']),
        checks: z.array(z.object({ item: z.string(), ok: z.boolean(), note: z.string() })),
        summary: z.string(),
      }),
      `Help decide whether to mark this business as a "Verified dealer". Check what can be checked from the data (GSTIN format — 15 characters, starts with the 2-digit state code, 33 for Tamil Nadu; phone; address vs ad locations; ad quality; reviews; reports). KYC needs a verified PAN, a verified owner ID (Aadhaar, Voter ID, Passport or Driving licence) and a verified business proof (GST certificate, Trade licence or RERA); kycDocuments lists what was submitted and its check status. List what still needs a check by the team.`,
      { dealer, ads, reviews, reports, kycDocuments },
    ),

  'write-notification': ({ brief, audience, category }) =>
    structured(
      z.object({ title_en: z.string(), body_en: z.string(), title_ta: z.string(), body_ta: z.string() }),
      `Write a push notification for the ZYN app from this brief, in English and in natural Tamil (not word-for-word). Title at most 60 characters, message at most 200 characters, friendly and clear, no hashtags. Keep place names, brand and model names in English.`,
      { brief, audience, category },
      'low',
    ),

  async ask({ question, history = [], snapshot }) {
    const messages = [
      ...history.slice(-10).map((m) => ({ role: m.role, content: m.content })),
      { role: 'user', content: question },
    ];
    const res = await getClient().beta.messages.create({
      model: MODEL,
      max_tokens: 16000,
      betas: BETAS,
      fallbacks: 'default',
      output_config: { effort: 'medium' },
      system: [
        {
          type: 'text',
          text: `${ZYN}\n\nAnswer the admin's questions using the current admin data below. Reply in the language they write in (English, Tamil or Tanglish). Be short; use a small table or list when it helps. Refer to ads by title and ID. If the data doesn't answer the question, say so.\n\n<admin_data>\n${JSON.stringify(snapshot)}\n</admin_data>`,
        },
      ],
      messages,
    });
    if (res.stop_reason === 'refusal') throw new AiError(422, 'The AI declined this request.');
    return { answer: res.content.filter((b) => b.type === 'text').map((b) => b.text).join('\n') };
  },
};

// ---------------------------------------------------------------- http

class AiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function errorReply(e) {
  if (e instanceof AiError) return [e.status, e.message];
  if (e instanceof Anthropic.AuthenticationError) return [401, 'Anthropic API key is missing or wrong. Put ANTHROPIC_API_KEY in admin/.env and restart.'];
  if (e instanceof Anthropic.PermissionDeniedError) return [403, 'This API key cannot use this model.'];
  if (e instanceof Anthropic.RateLimitError) return [429, 'Too many AI requests right now. Wait a minute and try again.'];
  if (e instanceof Anthropic.BadRequestError) return [400, `AI request rejected: ${e.message}`];
  if (e instanceof Anthropic.APIConnectionError) return [503, 'Could not reach the Anthropic API. Check the internet connection.'];
  if (e instanceof Anthropic.APIError) return [502, `AI service error (${e.status}). Try again.`];
  // Thrown by the client constructor when no credential is set at all.
  if (/api.?key|auth/i.test(String(e?.message))) return [401, 'Anthropic API key is missing. Put ANTHROPIC_API_KEY in admin/.env and restart.'];
  return [500, 'AI request failed.'];
}

function send(res, status, body) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json');
  res.end(JSON.stringify(body));
}

async function readJson(req) {
  let raw = '';
  for await (const chunk of req) {
    raw += chunk;
    if (raw.length > 2_000_000) throw new AiError(413, 'Request too large.');
  }
  try {
    return JSON.parse(raw || '{}');
  } catch {
    throw new AiError(400, 'Bad JSON.');
  }
}

/** Connect-style handler for POST /api/ai/<task>. */
export async function handleAi(req, res) {
  const task = (req.url || '').split('?')[0].replace(/^\/+/, '').replace(/^api\/ai\//, '');
  if (task === 'status') {
    return send(res, 200, { configured: Boolean(process.env.ANTHROPIC_API_KEY || process.env.ANTHROPIC_AUTH_TOKEN), model: MODEL });
  }
  if (req.method !== 'POST' || !tasks[task]) return send(res, 404, { error: 'Unknown AI task.' });
  try {
    const result = await tasks[task](await readJson(req));
    send(res, 200, result);
  } catch (e) {
    const [status, message] = errorReply(e);
    if (status >= 500) console.error('[zyn-ai]', task, e);
    send(res, status, { error: message });
  }
}
