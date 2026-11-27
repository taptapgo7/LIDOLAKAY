export async function sendEmailOtp(email: string, code: string): Promise<boolean> {
  const cleanEmail = String(email || '').trim().toLowerCase();
  const apiKey = process.env.RESEND_API_KEY || process.env.BREVO_API_KEY || process.env.EMAIL_API_KEY || '';
  const fromAddress = process.env.EMAIL_FROM || 'Lido Lakay <onboarding@resend.dev>';

  if (process.env.RESEND_API_KEY) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 5000);
    try {
      const res = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          'Authorization': 'Bearer ' + process.env.RESEND_API_KEY,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from: fromAddress,
          to: [cleanEmail],
          subject: 'Lido Lakay - Kod Verifikasyon Imel Ou',
          html: '<div style="font-family:Arial,sans-serif;padding:20px;background:#041957;color:#fff;border-radius:12px;"><h2 style="color:#FFD11A;margin-top:0;">Byenveni sou Lido Lakay!</h2><p>Men kod 6 chif pou verifye adres imel ou a:</p><div style="font-size:32px;font-weight:bold;letter-spacing:6px;color:#FFD11A;margin:16px 0;">' + code + '</div><p style="font-size:12px;color:#ccc;">Kod sa a valab pandan 30 minit.</p></div>',
        }),
        signal: controller.signal,
      });
      clearTimeout(timer);
      if (res.ok) return true;
      const errText = await res.text();
      console.warn('[LIDO LAKAY EMAIL API WARN]:', res.status, errText);
    } catch (err) {
      clearTimeout(timer);
      console.warn('[LIDO LAKAY EMAIL API ERR]:', err);
    }
  } else if (process.env.BREVO_API_KEY) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 5000);
    try {
      const senderEmail = (process.env.EMAIL_FROM || 'noreply@lidolakay.app').replace(/^.*<([^>]+)>$/, '').trim();
      const res = await fetch('https://api.brevo.com/v3/smtp/email', {
        method: 'POST',
        headers: {
          'api-key': process.env.BREVO_API_KEY,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          sender: { name: 'Lido Lakay', email: senderEmail },
          to: [{ email: cleanEmail }],
          subject: 'Lido Lakay - Kod Verifikasyon Imel Ou',
          htmlContent: '<div style="font-family:Arial,sans-serif;padding:20px;background:#041957;color:#fff;border-radius:12px;"><h2 style="color:#FFD11A;margin-top:0;">Byenveni sou Lido Lakay!</h2><p>Men kod 6 chif pou verifye adres imel ou a:</p><div style="font-size:32px;font-weight:bold;letter-spacing:6px;color:#FFD11A;margin:16px 0;">' + code + '</div><p style="font-size:12px;color:#ccc;">Kod sa a valab pandan 30 minit.</p></div>',
        }),
        signal: controller.signal,
      });
      clearTimeout(timer);
      if (res.ok) return true;
      const errText = await res.text();
      console.warn('[LIDO LAKAY BREVO WARN]:', res.status, errText);
    } catch (err) {
      clearTimeout(timer);
      console.warn('[LIDO LAKAY BREVO ERR]:', err);
    }
  } else if (apiKey && process.env.EMAIL_API_URL) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 5000);
    try {
      const res = await fetch(process.env.EMAIL_API_URL, {
        method: 'POST',
        headers: {
          'Authorization': 'Bearer ' + apiKey,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ to: cleanEmail, code }),
        signal: controller.signal,
      });
      clearTimeout(timer);
      if (res.ok) return true;
    } catch (err) {
      clearTimeout(timer);
      console.warn('[LIDO LAKAY CUSTOM EMAIL API ERR]:', err);
    }
  }

  console.log('[LIDOLAKAY EMAIL OTP] Pou: ' + cleanEmail + ' -> Kod Verifikasyon: ' + code);
  return false;
}