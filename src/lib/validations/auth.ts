import { z } from "zod";

const email = z.string().trim().toLowerCase().pipe(z.email("Enter a valid email."));

export const signInSchema = z.object({ email, password: z.string().min(1).max(72) });
export const signUpSchema = z.object({
  name: z.string().trim().min(2, "Enter your name.").max(80),
  email,
  password: z.string().min(8, "Use at least 8 characters.").max(72, "Use 72 characters or fewer."),
});
