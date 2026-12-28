"use client";
import Link from "next/link";
import { useActionState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { signInWithGoogle } from "@/server/google-actions";
import { signInAction, signUpAction } from "@/server/auth-actions";

export function AuthForm({ mode }: { mode: "sign-in" | "sign-up" }) {
  const isSignUp = mode === "sign-up";
  const [state, action, pending] = useActionState(isSignUp ? signUpAction : signInAction, {});
  const title = isSignUp ? "Create account" : "Sign in";

  return (
    <Card className="mx-auto max-w-sm">
      <CardHeader><CardTitle>{title}</CardTitle></CardHeader>
      <CardContent>
        <form action={action} className="space-y-4">
          {isSignUp && (
            <div className="space-y-2">
              <Label htmlFor="name">Name</Label>
              <Input id="name" name="name" autoComplete="name" defaultValue={state.name} required />
            </div>
          )}
          <div className="space-y-2">
            <Label htmlFor="email">Email</Label>
            <Input id="email" name="email" type="email" autoComplete="email" defaultValue={state.email} required />
          </div>
          <div className="space-y-2">
            <Label htmlFor="password">Password</Label>
            <Input id="password" name="password" type="password" autoComplete={isSignUp ? "new-password" : "current-password"} minLength={isSignUp ? 8 : 1} maxLength={72} required />
          </div>
          {state.error && <p role="alert" className="text-destructive text-sm">{state.error}</p>}
          <Button className="w-full" disabled={pending}>{pending ? "Please wait" : title}</Button>
        </form>
        <p className="text-muted-foreground my-3 text-center text-sm">or</p>
        <form action={signInWithGoogle}>
          <Button variant="outline" className="w-full">Continue with Google</Button>
        </form>
        {!isSignUp && <Link href="/forgot-password" className="mt-4 block text-sm underline">Forgot your password?</Link>}
        <Link href={isSignUp ? "/sign-in" : "/sign-up"} className="mt-4 block text-sm underline">
          {isSignUp ? "Already have an account? Sign in" : "New here? Create an account"}
        </Link>
      </CardContent>
    </Card>
  );
}
