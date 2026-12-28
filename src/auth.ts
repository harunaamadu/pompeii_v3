import NextAuth from "next-auth";
import Google from "next-auth/providers/google";
import Credentials from "next-auth/providers/credentials";
import bcrypt from "bcryptjs";
import { allow } from "@/server/rate-limit";
import { db } from "@/lib/db";
import { signInSchema } from "@/lib/validations/auth";

async function findOrCreateGoogleUser(rawEmail: string, name: string) {
  const email = rawEmail.toLowerCase();
  const existing = await db.user.findUnique({ where: { email } });
  if (!existing) return (await db.user.create({ data: { email, name, emailVerifiedAt: new Date() } })).id;
  if (!existing.emailVerifiedAt) {
    // Someone may have registered this address without owning it, so remove
    // that password and end its sessions before handing over the account.
    await db.user.update({
      where: { id: existing.id },
      data: { passwordHash: null, passwordChangedAt: new Date(), emailVerifiedAt: new Date() },
    });
  }
  return existing.id;
}

export const { handlers, auth, signIn, signOut } = NextAuth({
  session: { strategy: "jwt" }, // required for the Credentials provider
  pages: { signIn: "/sign-in" },
  providers: [
    Google, // reads AUTH_GOOGLE_ID and AUTH_GOOGLE_SECRET
    Credentials({
      credentials: { email: {}, password: {} },
      async authorize(credentials, request) {
        const parsed = signInSchema.safeParse(credentials);
        if (!parsed.success) return null;
        // Checked here so direct calls to the auth endpoint are limited too.
        const ip = request.headers.get("x-forwarded-for")?.split(",")[0] ?? "local";
        if (!(await allow(`login:${ip}:${parsed.data.email}`, 5, 15)) || !(await allow(`login-ip:${ip}`, 30, 15))) return null;
        const user = await db.user.findUnique({ where: { email: parsed.data.email } });
        if (!user?.passwordHash || !(await bcrypt.compare(parsed.data.password, user.passwordHash))) return null;
        return { id: user.id, name: user.name, email: user.email };
      },
    }),
  ],
  callbacks: {
    signIn({ account, profile }) {
      return account?.provider !== "google" || profile?.email_verified === true;
    },
    async jwt({ token, user, account }) {
      if (user && account?.provider === "google") {
        const id = await findOrCreateGoogleUser(user.email!, user.name ?? "Customer");
        return { ...token, sub: id, signedInAt: Date.now() };
      }
      if (user) return { ...token, sub: user.id, signedInAt: Date.now() };
      // A password reset signs out every session created before it.
      const record = await db.user.findUnique({ where: { id: token.sub }, select: { passwordChangedAt: true } });
      if (!record || (record.passwordChangedAt?.getTime() ?? 0) > Number(token.signedInAt ?? 0)) return null;
      return token;
    },
    session({ session, token }) {
      if (token.sub) session.user.id = token.sub;
      return session;
    },
  },
});
