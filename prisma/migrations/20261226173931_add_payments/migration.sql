-- CreateEnum
CREATE TYPE "PaymentStatus" AS ENUM ('UNPAID', 'PAID');

-- AlterTable
ALTER TABLE "Order" ADD COLUMN     "chargePesewas" INTEGER,
ADD COLUMN     "email" TEXT,
ADD COLUMN     "paymentMethod" TEXT NOT NULL DEFAULT 'delivery',
ADD COLUMN     "paymentStatus" "PaymentStatus" NOT NULL DEFAULT 'UNPAID';
