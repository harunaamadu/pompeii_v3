import { PasswordForm } from "@/components/auth/password-form";

export default async function ResetPasswordPage({ searchParams }: { searchParams: Promise<{ token?: string }> }) {
  return <PasswordForm token={(await searchParams).token ?? ""} />;
}
