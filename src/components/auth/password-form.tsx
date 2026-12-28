"use client";
import Link from "next/link";
import { useActionState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { requestReset, resetPassword } from "@/server/password-actions";

export function PasswordForm({ token }: { token?: string }) {
  const resetting = token !== undefined;
  const [state, action, pending] = useActionState(resetting ? resetPassword : requestReset, {});
  return (
    <Card className="mx-auto max-w-sm">
      <CardHeader><CardTitle>{resetting ? "Choose a new password" : "Reset your password"}</CardTitle></CardHeader>
      <CardContent>
        <form action={action} className="space-y-4">
          {resetting ? (
            <>
              <input type="hidden" name="token" value={token} />
              <Input name="password" type="password" autoComplete="new-password" minLength={8} maxLength={72} placeholder="New password" aria-label="New password" required />
            </>
          ) : (
            <Input name="email" type="email" autoComplete="email" placeholder="Email" aria-label="Email" required />
          )}
          {state.message && <p role="status" className="text-sm">{state.message}</p>}
          <Button className="w-full" disabled={pending}>{resetting ? "Save password" : "Send reset link"}</Button>
        </form>
        <Link href={resetting ? "/forgot-password" : "/sign-in"} className="mt-4 block text-sm underline">
          {resetting ? "Request a new link" : "Back to sign in"}
        </Link>
      </CardContent>
    </Card>
  );
}
