import crypto from 'crypto';
import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';
import { comparePin, hashPin } from '../utils/hash.util';
import { generateReferralCode, secureRandomInt } from '../utils/crypto.util';
import { signToken } from '../utils/jwt.util';
import { sendEmailOtp } from './email.service';
import { getFirebaseAdmin } from '../config/firebase';

interface OtpRecord {
  code: string;
  expiresAt: number;
  verified: boolean;
  attempts: number;
}

const phoneOtpStore = new Map<string, OtpRecord>();
const emailOtpStore = new Map<string, OtpRecord>();
const resetPinStore = new Map<string, { email: string; code: string; expiresAt: number; attempts: number }>();
const resetPasswordStore = new Map<string, { email: string; code: string; expiresAt: number; attempts: number }>();

export function normalizePhone(rawPhone: string, dialCode?: string): string {
  const cleanedRaw = String(rawPhone || '').trim();
  const digits = cleanedRaw.replace(/\D/g, '');
  if (!digits) {
    throw new AppError('Antre nimewo telefòn ou');
  }

  const cleanDial = String(dialCode || '').replace(/\D/g, '');
  if (cleanDial) {
    const localDigits = digits.startsWith(cleanDial) && digits.length > cleanDial.length
      ? digits.slice(cleanDial.length)
      : digits;
    const combined = `${cleanDial}${localDigits}`; if (combined.length >= 7 && combined.length <= 15) { return `+${combined}`;
    }
  }

  if (digits.length === 8) {
    return `+509${digits}`; } if (digits.startsWith('509') && digits.length === 11) { return `+${digits}`;
  }
  if (cleanedRaw.startsWith('+') && digits.length >= 7 && digits.length <= 15) {
    return `+${digits}`; } if (digits.length >= 7 && digits.length <= 15) { return `+${digits}`;
  }
  throw new AppError('Nimewo telefòn nan pa valid');
}

function normalizeEmail(rawEmail: string): string {
  const clean = String(rawEmail || '').trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(clean)) {
    throw new AppError('Adrès imèl la pa valid');
  }
  return clean;
}

function calculateAge(birthDate: Date): number {
  const today = new Date();
  let age = today.getFullYear() - birthDate.getFullYear();
  const m = today.getMonth() - birthDate.getMonth();
  if (m < 0 || (m === 0 && today.getDate() < birthDate.getDate())) {
    age--;
  }
  return age;
}

function safeCompareOtp(expected: string, actual: string): boolean {
  const a = Buffer.from(expected, 'utf8');
  const b = Buffer.from(actual, 'utf8');
  if (a.length !== b.length) {
    return false;
  }
  return crypto.timingSafeEqual(a, b);
}

export async function getActiveSmsProvider(): Promise<'EMAIL_ONLY'> {
  return 'EMAIL_ONLY';
}

export async function setActiveSmsProvider(_provider: string) {
  return prisma.systemSetting.upsert({
    where: { key: 'SMS_PROVIDER' },
    update: { value: 'EMAIL_ONLY' },
    create: { key: 'SMS_PROVIDER', value: 'EMAIL_ONLY' },
  });
}

export async function issuePhoneOtp(phone: string): Promise<{ code: string; sentViaSms: boolean }> {
  const code = String(secureRandomInt(100000, 999999));
  phoneOtpStore.set(phone, {
    code,
    expiresAt: Date.now() + 5 * 60 * 1000,
    verified: false,
    attempts: 0,
  });
  return { code, sentViaSms: false };
}

export async function verifyPhoneOtp(rawPhone: string, code: string): Promise<{ phone: string; verified: boolean }> {
  const phone = normalizePhone(rawPhone);
  const record = phoneOtpStore.get(phone);

  if (!record) {
    throw new AppError('Okenn kòd OTP pa voye pou nimewo sa a. Mande yon nouvo kòd.');
  }
  if (Date.now() > record.expiresAt) {
    phoneOtpStore.delete(phone);
    throw new AppError('Kòd OTP sa a ekspire. Klike sou Revoye Kòd la.');
  }
  record.attempts += 1;
  if (record.attempts > 3) {
    phoneOtpStore.delete(phone);
    throw new AppError('Ou fè twòp move esè OTP. Mande yon nouvo kòd.', 429);
  }
  if (!safeCompareOtp(record.code, code.trim())) {
    phoneOtpStore.set(phone, record);
    throw new AppError('Kòd OTP a pa kòrèk');
  }

  record.verified = true;
  phoneOtpStore.set(phone, record);
  return { phone, verified: true };
}

export async function verifyFirebasePhoneToken(rawPhone: string, firebaseIdToken: string) {
  const phone = normalizePhone(rawPhone);
  const fb = getFirebaseAdmin();
  if (!fb) {
    throw new AppError('Sèvis Firebase Admin poko konfigire ak service-account.json sou sèvè a', 500);
  }
  const decoded = await fb.auth().verifyIdToken(firebaseIdToken);
  if (!decoded.phone_number || normalizePhone(decoded.phone_number) !== phone) {
    throw new AppError('Nimewo telefòn Firebase la pa koresponn ak nimewo ou antre a', 403);
  }

  phoneOtpStore.set(phone, {
    code: 'FIREBASE_OK',
    expiresAt: Date.now() + 15 * 60 * 1000,
    verified: true,
    attempts: 0,
  });

  return { phone, verified: true };
}

export async function sendEmailVerificationCode(rawEmail: string) {
  const email = normalizeEmail(rawEmail);
  const existing = await prisma.user.findUnique({ where: { email } });
  if (existing) {
    throw new AppError('Adrès imèl sa a gen yon kont deja');
  }

  const code = String(secureRandomInt(100000, 999999));
  emailOtpStore.set(email, {
    code,
    expiresAt: Date.now() + 30 * 60 * 1000,
    verified: false,
    attempts: 0,
  });

  const sentViaEmail = await sendEmailOtp(email, code);
  return {
    email,
    sentViaEmail,
    devEmailOtp: !sentViaEmail && process.env.NODE_ENV !== 'production' ? code : undefined,
  };
}

export async function verifyEmailOtp(rawEmail: string, code: string) {
  const email = normalizeEmail(rawEmail);
  const record = emailOtpStore.get(email);

  if (!record) {
    throw new AppError('Klike sou Voye Kòd Imèl la anvan');
  }
  if (Date.now() > record.expiresAt) {
    emailOtpStore.delete(email);
    throw new AppError('Kòd imèl la ekspire. Mande yon nouvo kòd.');
  }
  record.attempts += 1;
  if (record.attempts > 3) {
    emailOtpStore.delete(email);
    throw new AppError('Twòp move tantativ sou kòd imèl la', 429);
  }
  if (!safeCompareOtp(record.code, code.trim())) {
    emailOtpStore.set(email, record);
    throw new AppError('Kòd imèl la pa kòrèk');
  }

  record.verified = true;
  emailOtpStore.set(email, record);
  return { email, verified: true };
}

export async function checkPhoneExists(rawPhone: string) {
  const phone = normalizePhone(rawPhone);
  const user = await prisma.user.findUnique({
    where: { phone },
    select: { id: true, fullName: true, username: true, avatarUrl: true, isActive: true, isDeleted: true },
  });

  if (!user || user.isDeleted) {
    return {
      exists: false,
      phone,
      smsProvider: 'EMAIL_ONLY',
      otpSent: false,
    };
  }

  if (!user.isActive) {
    throw new AppError('Kont sa a sispann pa administrasyon an', 403);
  }

  return {
    exists: true,
    phone,
    userPreview: {
      fullName: user.fullName,
      username: user.username,
      avatarUrl: user.avatarUrl,
    },
  };
}

export async function registerUser(input: {
  phone: string;
  email: string;
  pin: string;
  fullName: string;
  username: string;
  country?: string;
  city: string;
  address?: string;
  birthDate: string;
  avatarUrl?: string;
  referralCode?: string;
}) {
  const phone = normalizePhone(input.phone);
  const email = normalizeEmail(input.email);

  const emailRecord = emailOtpStore.get(email);
  if (!emailRecord || !emailRecord.verified) {
    throw new AppError('Ou dwe verifye adrès imèl ou ak kòd 6 chif la anvan', 403);
  }

  if (!/^\d{4,6}$/.test(input.pin)) {
    throw new AppError('Kòd PIN nan dwe gen 4 a 6 chif');
  }

  const parsedBirth = new Date(input.birthDate);
  if (Number.isNaN(parsedBirth.getTime())) {
    throw new AppError('Dat nesans lan pa valid');
  }

  if (calculateAge(parsedBirth) < 18) {
    throw new AppError('Ou dwe gen 18 an oswa plis pou w enskri sou Lido Lakay', 403);
  }

  const existingPhone = await prisma.user.findUnique({ where: { phone } });
  if (existingPhone) {
    throw new AppError('Nimewo telefòn sa a gen yon kont deja');
  }

  const existingEmail = await prisma.user.findUnique({ where: { email } });
  if (existingEmail) {
    throw new AppError('Adrès imèl sa a gen yon kont deja');
  }

  const cleanUsername = input.username.trim().toLowerCase().replace(/[^a-z0-9_]/g, '');
  if (cleanUsername.length < 3) {
    throw new AppError('Non itilizatè a dwe gen omwen 3 lèt oswa chif');
  }

  const existingUsername = await prisma.user.findUnique({ where: { username: cleanUsername } });
  if (existingUsername) {
    throw new AppError('Non itilizatè sa a pran deja, chwazi yon lòt');
  }

  let referrerId: string | undefined;
  if (input.referralCode && input.referralCode.trim().length > 0) {
    const referrer = await prisma.user.findUnique({
      where: { referralCode: input.referralCode.trim().toUpperCase() },
    });
    if (referrer) {
      referrerId = referrer.id;
    }
  }

  const pinHash = await hashPin(input.pin);
  const referralCode = generateReferralCode(cleanUsername);

  const user = await prisma.user.create({
    data: {
      phone,
      email,
      emailVerified: true,
      pinHash,
      fullName: input.fullName.trim(),
      username: cleanUsername,
      country: (input.country || 'Ayiti').trim(),
      city: input.city.trim(),
      address: input.address ? input.address.trim() : null,
      birthDate: parsedBirth,
      avatarUrl: input.avatarUrl || null,
      referralCode,
      referredById: referrerId,
      wallet: {
        create: {
          balance: 0,
          lockedBalance: 0,
        },
      },
    },
    include: { wallet: true },
  });

  phoneOtpStore.delete(phone);
  emailOtpStore.delete(email);

  const token = signToken({ userId: user.id, role: user.role });
  const { pinHash: _removed, ...safeUser } = user;
  return { token, user: safeUser };
}

export async function loginUser(rawPhone: string, pin: string) {
  const phone = normalizePhone(rawPhone);
  const user = await prisma.user.findUnique({
    where: { phone },
    include: { wallet: true },
  });

  if (!user || user.isDeleted) {
    throw new AppError('Idantifyan oswa kòd PIN nan pa kòrèk', 401);
  }
  if (!user.isActive) {
    throw new AppError('Kont sa a sispann', 403);
  }

  const valid = await comparePin(pin, user.pinHash);
  if (!valid) {
    throw new AppError('Idantifyan oswa kòd PIN nan pa kòrèk', 401);
  }

  const token = signToken({ userId: user.id, role: user.role });
  const { pinHash: _removed, ...safeUser } = user;
  return { token, user: safeUser };
}

function maskEmail(email: string): string {
  return email.replace(/(.{2}).+(@.+)/, '$1***$2');
}

async function resolveUserByEmailOrPhoneOrUsername(identifierRaw: string) {
  const clean = String(identifierRaw || '').trim().toLowerCase();
  if (!clean) {
    throw new AppError('Antre adrès imèl ou oswa non itilizatè ou', 400);
  }

  if (clean.includes('@')) {
    return prisma.user.findFirst({ where: { isDeleted: false, email: clean } });
  }

  const digits = clean.replace(/\D/g, '');
  if (digits.length >= 7) {
    const normalized = digits.length === 8 ? `+509${digits}` : `+${digits}`;
    return prisma.user.findFirst({
      where: {
        isDeleted: false,
        OR: [{ phone: normalized }, { username: clean }],
      },
    });
  }

  return prisma.user.findFirst({ where: { isDeleted: false, username: clean } });
}

export async function requestForgotPin(identifierRaw: string) {
  const user = await resolveUserByEmailOrPhoneOrUsername(identifierRaw);
  if (!user || user.isDeleted) {
    throw new AppError('Okenn kont pa jwenn ak enfòmasyon sa a', 404);
  }
  if (!user.email) {
    throw new AppError('Kont sa a pa gen adrès imèl anrejistre pou resevwa kòd OTP a', 400);
  }

  const email = user.email.toLowerCase();
  const code = String(secureRandomInt(100000, 999999));
  resetPinStore.set(email, { email, code, expiresAt: Date.now() + 15 * 60 * 1000, attempts: 0 });

  const sentEmail = await sendEmailOtp(email, code);
  return {
    email,
    maskedEmail: maskEmail(email),
    sentEmail,
    devResetCode: !sentEmail && process.env.NODE_ENV !== 'production' ? code : undefined,
  };
}

export async function confirmForgotPin(identifierRaw: string, code: string, newPin: string) {
  const cleanNewPin = String(newPin || '').trim();
  if (!/^\d{4,6}$/.test(cleanNewPin)) {
    throw new AppError('Nouvo kòd PIN nan dwe gen 4 a 6 chif');
  }

  const user = await resolveUserByEmailOrPhoneOrUsername(identifierRaw);
  if (!user || !user.email) {
    throw new AppError('Kont pa jwenn oswa pa gen adrès imèl', 404);
  }

  const email = user.email.toLowerCase();
  const record = resetPinStore.get(email);
  if (!record || Date.now() > record.expiresAt) {
    resetPinStore.delete(email);
    throw new AppError('Kòd rekiperasyon PIN nan ekspire. Mande yon nouvo kòd sou imèl ou.');
  }

  record.attempts += 1;
  if (record.attempts > 4) {
    resetPinStore.delete(email);
    throw new AppError('Twòp move esè. Mande yon nouvo kòd.', 429);
  }

  if (!safeCompareOtp(record.code, String(code || '').trim())) {
    resetPinStore.set(email, record);
    throw new AppError('Kòd rekiperasyon PIN nan pa kòrèk');
  }

  await prisma.user.update({
    where: { id: user.id },
    data: { pinHash: await hashPin(cleanNewPin) },
  });
  resetPinStore.delete(email);
  return { email, maskedEmail: maskEmail(email), reset: true };
}

export async function requestForgotPassword(identifierRaw: string) {
  const user = await resolveUserByEmailOrPhoneOrUsername(identifierRaw);
  if (!user || user.isDeleted) {
    throw new AppError('Okenn kont pa jwenn ak imèl oswa non itilizatè sa a', 404);
  }
  if (!user.email) {
    throw new AppError('Kont sa a pa gen adrès imèl anrejistre pou resevwa kòd OTP a', 400);
  }

  const email = user.email.toLowerCase();
  const code = String(secureRandomInt(100000, 999999));
  resetPasswordStore.set(email, { email, code, expiresAt: Date.now() + 15 * 60 * 1000, attempts: 0 });

  const sentEmail = await sendEmailOtp(email, code);
  return {
    email,
    maskedEmail: maskEmail(email),
    sentEmail,
    devResetCode: !sentEmail && process.env.NODE_ENV !== 'production' ? code : undefined,
  };
}

export async function confirmForgotPassword(identifierRaw: string, code: string, newPassword: string) {
  const cleanPwd = String(newPassword || '');
  if (cleanPwd.length < 6) {
    throw new AppError('Nouvo modpas la dwe gen omwen 6 karaktè');
  }

  const user = await resolveUserByEmailOrPhoneOrUsername(identifierRaw);
  if (!user || !user.email) {
    throw new AppError('Kont pa jwenn oswa pa gen adrès imèl', 404);
  }

  const email = user.email.toLowerCase();
  const record = resetPasswordStore.get(email);
  if (!record || Date.now() > record.expiresAt) {
    resetPasswordStore.delete(email);
    throw new AppError('Kòd rekiperasyon modpas la ekspire. Mande yon nouvo kòd sou imèl ou.');
  }

  record.attempts += 1;
  if (record.attempts > 4) {
    resetPasswordStore.delete(email);
    throw new AppError('Twòp move esè. Mande yon nouvo kòd.', 429);
  }

  if (!safeCompareOtp(record.code, String(code || '').trim())) {
    resetPasswordStore.set(email, record);
    throw new AppError('Kòd rekiperasyon modpas la pa kòrèk');
  }

  const passwordHash = await hashPin(cleanPwd);
  await prisma.user.update({
    where: { id: user.id },
    data: { passwordHash },
  });
  resetPasswordStore.delete(email);
  return { email, maskedEmail: maskEmail(email), reset: true };
}

export async function sendVerificationEmailCode(email: string, _fullName: string, code: string) {
  await sendEmailOtp(email, code);
}

export async function registerPlayerAccount(input: {
  fullName: string;
  username: string;
  email: string;
  phone: string;
  countryCode?: string;
  birthDate?: string;
  country?: string;
  city?: string;
  address?: string;
  referralCode?: string;
  avatarUrl?: string;
  password: string;
  pin: string;
}) {
  const fullName = String(input.fullName || '').trim();
  const username = String(input.username || '').trim().toLowerCase().replace(/[^a-z0-9_.]/g, '');
  const email = String(input.email || '').trim().toLowerCase();
  const phone = normalizePhone(String(input.phone || ''), input.countryCode);
  const country = String(input.country || '').trim();
  const city = String(input.city || '').trim();
  const address = String(input.address || '').trim() || null;
  const referredByCode = String(input.referralCode || '').trim().toUpperCase() || null;
  const avatarUrl = String(input.avatarUrl || '').trim() || null;
  const password = String(input.password || '');
  const pin = String(input.pin || '').trim();

  if (fullName.length < 3) throw new AppError('Antre non konplè ou (omwen 3 lèt)');
  if (username.length < 3) throw new AppError('Non itilizatè a dwe gen omwen 3 karaktè');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new AppError('Antre yon adrès imèl ki valid');
  if (!input.birthDate) throw new AppError('Chwazi dat nesans ou');
  const parsedBirthDate = new Date(String(input.birthDate));
  if (Number.isNaN(parsedBirthDate.getTime())) throw new AppError('Dat nesans lan pa valid');
  if (calculateAge(parsedBirthDate) < 18) throw new AppError('Ou dwe gen 18 an oswa plis pou w enskri sou Lido Lakay', 403);
  if (country.length < 2) throw new AppError('Chwazi peyi kote w ap viv');
  if (city.length < 2) throw new AppError('Antre vil kote w ap viv');
  if (password.length < 6) throw new AppError('Modpas la dwe gen omwen 6 karaktè');
  if (!/^\d{4}$/.test(pin)) throw new AppError('Kòd PIN sekirite a dwe gen egzakteman 4 chif');

  if (referredByCode) {
    const sponsor = await prisma.user.findUnique({ where: { referralCode: referredByCode } });
    if (!sponsor) {
      throw new AppError('Kòd parenaj sa a pa egziste. Verifye li oswa kite l vid.');
    }
  }

  const existingUser = await prisma.user.findFirst({
    where: {
      OR: [{ username }, { email }, { phone }],
    },
  });
  if (existingUser) {
    if (existingUser.username === username) throw new AppError('Non itilizatè sa a deja pran');
    if (existingUser.email === email) throw new AppError('Imèl sa a deja anrejistre sou yon lòt kont');
    throw new AppError('Nimewo telefòn sa a deja asosye ak yon lòt kont');
  }

  const passwordHash = await hashPin(password);
  const pinHash = await hashPin(pin);
  const emailVerifyCode = Math.floor(100000 + Math.random() * 900000).toString();
  const emailVerifyExp = new Date(Date.now() + 30 * 60 * 1000);

  const created = await prisma.user.create({
    data: {
      fullName,
      username,
      email,
      phone,
      birthDate: parsedBirthDate,
      country,
      city,
      address,
      referralCode: generateReferralCode(username),
      referredByCode,
      avatarUrl,
      passwordHash,
      pinHash,
      emailVerified: false,
      emailVerifyCode,
      emailVerifyExp,
      wallet: { create: { balance: 0 } },
    },
  });

  await sendVerificationEmailCode(email, fullName, emailVerifyCode);

  const token = signToken({ userId: created.id, role: created.role });
  return {
    token,
    refreshToken: token,
    requiresEmailVerification: true,
    user: {
      id: created.id,
      fullName: created.fullName,
      username: created.username,
      email: created.email,
      phone: created.phone,
      birthDate: created.birthDate,
      country: created.country,
      city: created.city,
      address: created.address,
      avatarUrl: created.avatarUrl,
      emailVerified: created.emailVerified,
      role: created.role,
      level: created.level,
      xp: created.xp,
    },
  };
}

export async function verifyUserEmailCode(userId: string, code: string) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw new AppError('Itilizatè pa jwenn', 404);
  if (user.emailVerified) return { emailVerified: true };

  const cleanCode = String(code || '').trim();
  if (!user.emailVerifyCode || user.emailVerifyCode !== cleanCode) {
    throw new AppError('Kòd verifikasyon imèl la pa kòrèk', 400);
  }
  if (user.emailVerifyExp && user.emailVerifyExp.getTime() < Date.now()) {
    throw new AppError('Kòd la ekspire. Klike sou Revoye Kòd la.', 400);
  }

  await prisma.user.update({
    where: { id: userId },
    data: {
      emailVerified: true,
      emailVerifyCode: null,
      emailVerifyExp: null,
    },
  });

  return { emailVerified: true };
}

export async function resendUserEmailCode(userId: string) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user || !user.email) throw new AppError('Adrès imèl pa jwenn', 404);

  const emailVerifyCode = Math.floor(100000 + Math.random() * 900000).toString();
  const emailVerifyExp = new Date(Date.now() + 30 * 60 * 1000);

  await prisma.user.update({
    where: { id: userId },
    data: { emailVerifyCode, emailVerifyExp },
  });

  await sendVerificationEmailCode(user.email, user.fullName, emailVerifyCode);
  return { sent: true };
}

export async function loginWithIdentifierAndPassword(rawIdentifier: string, password: string) {
  const identifier = String(rawIdentifier || '').trim().toLowerCase();
  if (!identifier || !password) {
    throw new AppError('Antre imèl oswa non itilizatè ou ak modpas ou');
  }

  const user = await prisma.user.findFirst({
    where: {
      isDeleted: false,
      OR: [{ email: identifier }, { username: identifier }],
    },
  });

  if (!user) {
    throw new AppError('Imèl, non itilizatè oswa modpas la pa kòrèk', 401);
  }
  if (user.isBlocked) {
    throw new AppError('Kont ou an sispann. Kontakte sipò Lido Lakay.', 403);
  }

  const hashToVerify = user.passwordHash || user.pinHash;
  const valid = await comparePin(password, hashToVerify);
  if (!valid) {
    throw new AppError('Imèl, non itilizatè oswa modpas la pa kòrèk', 401);
  }

  if (!user.emailVerified && user.email) {
    await resendUserEmailCode(user.id);
  }

  const token = signToken({ userId: user.id, role: user.role });
  return {
    token,
    refreshToken: token,
    requiresEmailVerification: !user.emailVerified,
    user: {
      id: user.id,
      fullName: user.fullName,
      username: user.username,
      email: user.email,
      phone: user.phone,
      birthDate: user.birthDate,
      country: user.country,
      city: user.city,
      address: user.address,
      avatarUrl: user.avatarUrl,
      emailVerified: user.emailVerified,
      role: user.role,
      level: user.level,
      xp: user.xp,
    },
  };
}

export async function verifyAppLockPin(userId: string, pin: string) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw new AppError('Itilizatè pa jwenn', 404);
  const ok = await comparePin(String(pin || '').trim(), user.pinHash);
  if (!ok) throw new AppError('Kòd PIN nan pa kòrèk', 401);
  return { unlocked: true };
}
