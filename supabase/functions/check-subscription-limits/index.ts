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

    // Get landlord subscription + plan features
    const { data: sub } = await supabase
      .from("landlord_subscriptions")
      .select("*, plan:subscription_plans(*)")
      .eq("landlord_id", user.id)
      .eq("status", "active")
      .single();

    const plan = sub?.plan ?? null;
    const features: string[] = plan?.features ?? [];
    const maxRooms: number = plan?.max_rooms ?? 3;
    const maxTenants: number = plan?.max_tenants ?? 3;

    // Count current rooms and tenants
    const [roomsRes, tenantsRes] = await Promise.all([
      supabase
        .from("rooms")
        .select("id", { count: "exact", head: true })
        .eq("landlord_id", user.id),
      supabase
        .from("tenants")
        .select("id", { count: "exact", head: true })
        .eq("landlord_id", user.id)
        .eq("is_active", true),
    ]);

    const roomCount = roomsRes.count ?? 0;
    const tenantCount = tenantsRes.count ?? 0;

    const isUnlimited = maxRooms === -1;

    const result = {
      plan_name: plan?.name ?? "Free",
      can_add_room: isUnlimited || roomCount < maxRooms,
      can_add_tenant: isUnlimited || tenantCount < maxTenants,
      room_count: roomCount,
      tenant_count: tenantCount,
      max_rooms: maxRooms,
      max_tenants: maxTenants,
      features: {
        utility_billing: features.includes("utility_billing"),
        reports: features.includes("reports"),
        pdf_soa: features.includes("pdf_soa"),
        multi_property: features.includes("multi_property"),
      },
    };

    return new Response(JSON.stringify({ data: result }), {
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
