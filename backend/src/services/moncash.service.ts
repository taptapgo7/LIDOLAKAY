import https from 'https';
import { URL } from 'url';
import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';
import { sendPushNotification } from './fcm.service';

const MODE = (process.env.MONCASH_MODE || 'sandbox').toLowerCase();
const CLIENT_ID = process.env.MONCASH_CLIENT_ID || '';
const CLIENT_SECRET = process.env.MONCASH_CLIENT_SECRET || '';

const API_BASE =
  MODE === 'live'
    ? 'https://moncashbutton.digicelgroup.com/Api'
    : 'https://sandbox.moncashbutton.digicelgroup.com/Api';

const REDIRECT_BASE =
  MODE === 'live'
    ? 'https://moncashbutton.digicelgroup.com/Moncash-middleware'
    : 'https://sandbox.moncashbutton.digicelgroup.com/Moncash-middleware';

function httpsJsonRequest(
  targetUrl: string,
  options: {
    method: 'POST' | 'GET';
    headers: Record<string, string>;
    body?: string;
    timeoutMs?: number;
  },
  fallbackMsg: string
): Promise<Record<string, unknown>> {
  return new Promise((resolve, reject) => {
    const parsedUrl = new URL(targetUrl);
    const req = https.request(
      {
        protocol: parsedUrl.protocol,
        hostname: parsedUrl.hostname,
        port: parsedUrl.port || 443,
        path: `${parsedUrl.pathname}${parsedUrl.search}`,
        method: options.method,
        headers: {
          ...options.headers,
          ...(options.body ? { 'Content-Length': Buffer.byteLength(options.body).toString() } : {}),
        },
        timeout: options.timeoutMs ?? 8000,
      },
      (res) => {
        let rawText = '';
        res.setEncoding('utf8');
        res.on('data', (chunk) => {
          rawText += chunk;
        });
        res.on('end', () => {
          const status = res.statusCode || 502;
          let parsed: Record<string, unknown> = {};
          if (rawText) {
            try {
              parsed = JSON.parse(rawText) as Record<string, unknown>;
            } catch {
              reject(new AppError(`${fallbackMsg} (HTTP ${status}: ${rawText.slice(0, 140)})`, 502));
              return;
            }
          }

          if (status < 200 || status >= 300) {
            const errDesc =
              (typeof parsed.error_description === 'string' && parsed.error_description) ||
              (typeof parsed.message === 'string' && parsed.message) ||
              (typeof parsed.error === 'string' && parsed.error) ||
              `${fallbackMsg} (HTTP ${status})`;
            reject(new AppError(errDesc, 502));
            return;
          }

          resolve(parsed);
        });
      }
    );

    req.on('timeout', () => {
      req.destroy();
      reject(new AppError(`${fallbackMsg}: timeout (pa gen repons nan 8s)`, 502));
    });

    req.on('error', (err: NodeJS.ErrnoException) => {
      const codeStr = err.code ? `[${err.code}] ` : '';
      reject(new AppError(`${fallbackMsg}: ${codeStr}${err.message || 'koneksyon echwe'}`, 502));
    });

    if (options.body) {
      req.write(options.body);
    }
    req.end();
  });
}

async function getMonCashAccessToken(): Promise<string> {
  if (!CLIENT_ID || !CLIENT_SECRET) {
    throw new AppError('Konfigirasyon MonCash manke sou sèvè a', 500);
  }

  const basicAuth = Buffer.from(`${CLIENT_ID}:${CLIENT_SECRET}`).toString('base64');
  const body = new URLSearchParams({
    scope: 'read,write',
    grant_type: 'client_credentials',
  }).toString();

  const json = await httpsJsonRequest(
    `${API_BASE}/oauth/token`,
    {
      method: 'POST',
      headers: {
        Authorization: `Basic ${basicAuth}`,
        'Content-Type': 'application/x-www-form-urlencoded',
        Accept: 'application/json',
      },
      body,
      timeoutMs: 8000,
    },
    'Erè otantifikasyon MonCash'
  );

  const token = typeof json.access_token === 'string' ? json.access_token : '';
  if (!token) {
    throw new AppError('MonCash pa voye access_token valab', 502);
  }

  return token;
}

export async function createMonCashPayment(userId: string, amount: number) {
  const cleanAmount = Math.round(Number(amount));
  if (Number.isNaN(cleanAmount) || cleanAmount < 25 || cleanAmount > 100000) {
    throw new AppError('Montan depo MonCash la dwe ant 25 HTG ak 100,000 HTG');
  }

  const orderId = `LLK-MC-${Date.now()}-${Math.floor(1000 + Math.random() * 9000)}`;
  const accessToken = await getMonCashAccessToken();

  const json = await httpsJsonRequest(
    `${API_BASE}/v1/CreatePayment`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify({
        amount: cleanAmount,
        orderId,
      }),
      timeoutMs: 8000,
    },
    'MonCash pa rive jenere lyen pèman an'
  );

  const paymentTokenObj = json.payment_token as { token?: string; expired?: string } | undefined;
  const token = paymentTokenObj?.token || '';
  if (!token) {
    throw new AppError('MonCash pa voye payment_token an', 502);
  }

  const txRecord = await prisma.transaction.create({
    data: {
      userId,
      type: 'DEPOSIT',
      method: 'MONCASH',
      amount: cleanAmount,
      status: 'PENDING',
      externalRef: orderId,
      adminNote: 'MonCash Otomatik (Ap tann konfimasyon)',
    },
  });

  return {
    transactionId: txRecord.id,
    orderId,
    amount: cleanAmount,
    paymentToken: token,
    redirectUrl: `${REDIRECT_BASE}/Payment/Redirect?token=${encodeURIComponent(token)}`,
    mode: MODE,
  };
}

export async function verifyAndCreditMonCashOrder(params: {
  orderId?: string;
  moncashTransactionId?: string;
  userId?: string;
}) {
  const { orderId, moncashTransactionId, userId } = params;
  if (!orderId && !moncashTransactionId) {
    throw new AppError('orderId oswa transactionId MonCash obligatwa');
  }

  const accessToken = await getMonCashAccessToken();
  const endpoint = orderId ? `${API_BASE}/v1/RetrieveOrderPayment` : `${API_BASE}/v1/RetrieveTransactionPayment`;
  const payload = orderId ? { orderId } : { transactionId: moncashTransactionId };

  const json = await httpsJsonRequest(
    endpoint,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify(payload),
      timeoutMs: 8000,
    },
    'Pa ka verifye pèman an sou MonCash'
  );

  const pay = json.payment as
    | {
        reference?: string;
        transaction_id?: string | number;
        cost?: number;
        message?: string;
        payer?: string;
      }
    | undefined;

  if (!pay) {
    throw new AppError('Pèman MonCash la poko konfime sou Digicel', 400);
  }

  const isSuccess = String(pay.message || '').toLowerCase() === 'successful';
  if (!isSuccess) {
    throw new AppError(`Estati pèman MonCash: ${pay.message || 'Poko peye'}`, 400);
  }

  const resolvedOrderId = String(pay.reference || orderId || '').trim();
  const digicelTxId = String(pay.transaction_id || moncashTransactionId || '').trim();
  const paidAmount = Number(pay.cost || 0);

  const txRecord = await prisma.transaction.findFirst({
    where: {
      OR: [
        ...(resolvedOrderId ? [{ externalRef: resolvedOrderId }] : []),
        ...(digicelTxId ? [{ externalRef: digicelTxId }] : []),
      ],
      ...(userId ? { userId } : {}),
    },
  });

  if (!txRecord) {
    throw new AppError('Tranzaksyon sa a pa jwenn nan sistèm Lido Lakay', 404);
  }

  if (txRecord.status === 'COMPLETED') {
    const wallet = await prisma.wallet.findUnique({ where: { userId: txRecord.userId } });
    return {
      alreadyCredited: true,
      amount: Number(txRecord.amount),
      balance: Number(wallet?.balance || 0),
      digicelTransactionId: digicelTxId,
    };
  }

  const creditAmount = paidAmount > 0 ? paidAmount : Number(txRecord.amount);

  const updatedWallet = await prisma.$transaction(async (tx) => {
    await tx.transaction.update({
      where: { id: txRecord.id },
      data: {
        status: 'COMPLETED',
        externalRef: digicelTxId || resolvedOrderId,
        targetPhone: pay.payer || txRecord.targetPhone,
        adminNote: `Valide otomatikman via MonCash (${MODE.toUpperCase()}) • Order: ${resolvedOrderId}`,
      },
    });

    return tx.wallet.update({
      where: { userId: txRecord.userId },
      data: {
        balance: { increment: creditAmount },
      },
    });
  });

  await sendPushNotification(
    txRecord.userId,
    'Depo MonCash Konfime!',
    `Bous Lido Lakay ou kredite otomatikman ak ${creditAmount} HTG!`,
    'WALLET'
  );

  return {
    alreadyCredited: false,
    amount: creditAmount,
    balance: Number(updatedWallet.balance),
    digicelTransactionId: digicelTxId,
  };
}