-- AlterTable
ALTER TABLE "UserProfile" ADD COLUMN "vibe" TEXT,
ADD COLUMN "favoritePlaceIds" TEXT[] DEFAULT ARRAY[]::TEXT[];
