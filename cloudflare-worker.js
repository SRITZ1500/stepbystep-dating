// Cloudflare Worker for Performance Ledger System
// Handles encrypted data sync and edge compute

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    
    // CORS headers
    const corsHeaders = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization, X-Tunnel-Secret',
    };
    
    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: corsHeaders });
    }
    
    // Verify tunnel secret
    const tunnelSecret = request.headers.get('X-Tunnel-Secret');
    if (tunnelSecret !== env.TUNNEL_SECRET) {
      return new Response('Unauthorized', { status: 401 });
    }
    
    // Route handlers
    if (url.pathname === '/api/sync' && request.method === 'POST') {
      return handleSync(request, env, corsHeaders);
    }
    
    if (url.pathname.startsWith('/api/delta/') && request.method === 'GET') {
      return handleGetDelta(request, env, corsHeaders);
    }
    
    if (url.pathname === '/api/health') {
      return new Response(JSON.stringify({ status: 'ok', timestamp: Date.now() }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }
    
    return new Response('Not Found', { status: 404, headers: corsHeaders });
  },
};

async function handleSync(request, env, corsHeaders) {
  try {
    const payload = await request.json();
    
    // Validate encrypted payload structure
    if (!payload.ciphertext || !payload.iv || !payload.authTag) {
      return new Response('Invalid payload', { status: 400, headers: corsHeaders });
    }
    
    // Store in KV with TTL
    const key = `delta:${payload.timestamp}`;
    await env.PERFORMANCE_LEDGER_KV.put(key, JSON.stringify(payload), {
      expirationTtl: 86400 * 30, // 30 days
    });
    
    // Optionally store in R2 for long-term archive
    if (env.PERFORMANCE_LEDGER_R2) {
      await env.PERFORMANCE_LEDGER_R2.put(
        `archive/${key}.json`,
        JSON.stringify(payload),
        {
          httpMetadata: {
            contentType: 'application/json',
          },
          customMetadata: {
            encrypted: 'true',
            keyId: payload.keyId,
          },
        }
      );
    }
    
    return new Response(JSON.stringify({ success: true, key }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
}

async function handleGetDelta(request, env, corsHeaders) {
  try {
    const url = new URL(request.url);
    const key = url.pathname.replace('/api/delta/', '');
    
    // Retrieve from KV
    const payload = await env.PERFORMANCE_LEDGER_KV.get(`delta:${key}`, 'json');
    
    if (!payload) {
      return new Response('Not Found', { status: 404, headers: corsHeaders });
    }
    
    return new Response(JSON.stringify(payload), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
}
