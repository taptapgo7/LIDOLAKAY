export async function sendOtpSms(phone: string, code: string): Promise<boolean> {
  const message = `Lido Lakay: Kòd verifikasyon ou se ${code}. Li valid pou 5 minit. Pa pataje l ak pèsonn.`;

  // 1. Si Vonage konfigire nan .env
  const vonageKey = process.env.VONAGE_API_KEY;
  const vonageSecret = process.env.VONAGE_API_SECRET;
  if (vonageKey && vonageSecret) {
    const toDigits = phone.replace(/\D/g, '');
    const res = await fetch('https://rest.nexmo.com/sms/json', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        api_key: vonageKey,
        api_secret: vonageSecret,
        to: toDigits,
        from: process.env.SMS_SENDER_NAME || 'LidoLakay',
        text: message,
      }),
    });
    const data = (await res.json()) as { messages?: Array<{ status: string; 'error-text'?: string }> };
    const status = data.messages?.[0]?.status;
    if (status !== '0') {
      throw new Error(`Erè SMS Vonage: ${data.messages?.[0]?.['error-text'] || 'Pa ka voye SMS'}`);
    }
    return true;
  }

  // 2. Si Twilio konfigire nan .env
  const twilioSid = process.env.TWILIO_ACCOUNT_SID;
  const twilioToken = process.env.TWILIO_AUTH_TOKEN;
  const twilioFrom = process.env.TWILIO_PHONE_NUMBER;
  if (twilioSid && twilioToken && twilioFrom) {
    const authHeader = Buffer.from(`${twilioSid}:${twilioToken}`).toString('base64');
    const body = new URLSearchParams({
      To: phone,
      From: twilioFrom,
      Body: message,
    });
    const res = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${twilioSid}/Messages.json`, {
      method: 'POST',
      headers: {
        Authorization: `Basic ${authHeader}`,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body.toString(),
    });
    if (!res.ok) {
      throw new Error('Erè SMS Twilio: Pa ka voye SMS la');
    }
    return true;
  }

  // 3. Mòd devlopman lokal (poko gen kle SMS nan .env)
  process.stdout.write(`[LIDO LAKAY OTP - MÒD DEV] Nimewo: ${phone} -> Kòd: ${code}\n`);
  return false;
}