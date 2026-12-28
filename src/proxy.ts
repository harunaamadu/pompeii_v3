import { NextResponse } from "next/server";
import { auth } from "@/auth";

export const proxy = auth((req) => {
  if (!req.auth) return NextResponse.redirect(new URL("/sign-in", req.url));
});

export const config = {
  matcher: ["/", "/shop", "/products/:path*", "/account/:path*", "/admin/:path*", "/wishlist"],
};
