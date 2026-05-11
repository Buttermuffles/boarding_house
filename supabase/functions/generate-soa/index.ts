import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    );

    // Verify auth
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }
    const {
      data: { user },
      error: authErr,
    } = await supabase.auth.getUser(authHeader.replace("Bearer ", ""));
    if (authErr || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Get landlord subscription to verify PDF SOA feature
    const { data: sub } = await supabase
      .from("landlord_subscriptions")
      .select("*, plan:subscription_plans(*)")
      .eq("landlord_id", user.id)
      .eq("status", "active")
      .single();

    const features: string[] = sub?.plan?.features ?? [];
    if (!features.includes("pdf_soa")) {
      return new Response(
        JSON.stringify({
          error: "PDF SOA is not available on your current plan",
        }),
        {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const body = await req.json();
    const { tenant_id, billing_month } = body;
    if (!tenant_id || !billing_month) {
      return new Response(
        JSON.stringify({ error: "Missing tenant_id or billing_month" }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // Gather data for SOA
    const [tenantRes, paymentsRes, utilityBillsRes] = await Promise.all([
      supabase
        .from("tenants")
        .select("*, profile:profiles(*), room:rooms(*)")
        .eq("id", tenant_id)
        .single(),
      supabase
        .from("payments")
        .select("*")
        .eq("tenant_id", tenant_id)
        .eq("billing_month", billing_month),
      supabase
        .from("utility_bills")
        .select("*")
        .eq("tenant_id", tenant_id)
        .eq("billing_month", billing_month),
    ]);

    const tenant = tenantRes.data;
    const payments = paymentsRes.data ?? [];
    const utilityBills = utilityBillsRes.data ?? [];

    if (!tenant) {
      return new Response(JSON.stringify({ error: "Tenant not found" }), {
        status: 404,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const totalDue = payments.reduce(
      (acc: number, p: { amount: number }) => acc + Number(p.amount),
      0,
    );
    const totalPaid = payments
      .filter((p: { status: string }) => p.status === "Paid")
      .reduce(
        (acc: number, p: { amount_paid: number }) =>
          acc + Number(p.amount_paid),
        0,
      );
    const balance = totalDue - totalPaid;

    const soa = {
      generated_at: new Date().toISOString(),
      billing_month,
      tenant: {
        name: `${tenant.profile?.first_name ?? ""} ${tenant.profile?.last_name ?? ""}`.trim(),
        email: tenant.profile?.email ?? "",
        room_number: tenant.room?.room_number ?? "",
        monthly_rent: tenant.monthly_rent,
        move_in_date: tenant.move_in_date,
      },
      payments,
      utility_bills: utilityBills,
      summary: {
        total_due: totalDue,
        total_paid: totalPaid,
        balance,
      },
    };

    return new Response(JSON.stringify({ data: soa }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
