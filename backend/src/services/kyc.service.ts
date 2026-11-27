import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';
import { sendPushNotification } from './fcm.service';

export async function submitKyc(input: {
  userId: string;
  documentType: string;
  documentNumber: string;
  idFrontUrl: string;
  selfieUrl: string;
}) {
  const user = await prisma.user.findUnique({ where: { id: input.userId } });
  if (!user) {
    throw new AppError('Itilizatè pa jwenn', 404);
  }

  if (user.kycStatus === 'APPROVED') {
    throw new AppError('Kont ou deja verifye (KYC Apwouve)');
  }

  if (user.kycStatus === 'PENDING') {
    throw new AppError('Ou gen yon demann KYC k ap verifye deja');
  }

  const submission = await prisma.$transaction(async (tx) => {
    const created = await tx.kycSubmission.create({
      data: {
        userId: input.userId,
        documentType: input.documentType,
        documentNumber: input.documentNumber.trim(),
        idFrontUrl: input.idFrontUrl,
        selfieUrl: input.selfieUrl,
        status: 'PENDING',
      },
    });

    await tx.user.update({
      where: { id: input.userId },
      data: { kycStatus: 'PENDING' },
    });

    return created;
  });

  return submission;
}

export async function reviewKycSubmission(submissionId: string, approved: boolean, rejectionReason?: string) {
  const submission = await prisma.kycSubmission.findUnique({
    where: { id: submissionId },
  });

  if (!submission) {
    throw new AppError('Dosye KYC pa jwenn', 404);
  }

  const newStatus = approved ? 'APPROVED' : 'REJECTED';

  const updated = await prisma.$transaction(async (tx) => {
    const kyc = await tx.kycSubmission.update({
      where: { id: submissionId },
      data: {
        status: newStatus,
        rejectionReason: approved ? null : rejectionReason || 'Dokiman yo pa klè',
        reviewedAt: new Date(),
      },
    });

    await tx.user.update({
      where: { id: submission.userId },
      data: { kycStatus: newStatus },
    });

    return kyc;
  });

  if (approved) {
    await sendPushNotification(
      submission.userId,
      'KYC Apwouve',
      'Idantite w verifye avèk siksè. Ou ka fè retrè kòb ou nenpòt lè.',
      'KYC'
    );
  } else {
    await sendPushNotification(
      submission.userId,
      'KYC Refize',
      `Verifikasyon w lan refize: ${rejectionReason || 'Tanpri voye foto pi klè'}.`,
      'KYC'
    );
  }

  return updated;
}