import { Router } from 'express';
import { z } from 'zod';

import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { env } from '../config/env.js';
import { authenticate } from '../middleware/authenticate.js';
import { escapeTelegramHtml, telegramConfigured, telegramSendMessage } from '../services/telegram.js';
import { ForbiddenError, NotFoundError, ValidationError } from '../utils/AppError.js';
import { validationMessage } from '../middleware/errorHandler.js';

const router = Router();

const propertyPurposeSchema = z.enum(['rent', 'sale']);
const propertyTypeSchema = z.enum([
  'apartment',
  'villa',
  'house',
  'condominium',
  'shared_house',
  'commercial',
  'office',
  'land',
]);
const propertyStatusSchema = z.enum([
  'draft',
  'pending_review',
  'approved',
  'rejected',
  'archived',
]);

const createPropertySchema = z.object({
  purpose: propertyPurposeSchema,
  type: propertyTypeSchema,
  title: z.string().trim().min(4).max(140),
  description: z.string().trim().max(3000).optional().nullable(),
  priceEtb: z.number().int().positive(),
  bedrooms: z.number().int().min(0).default(0),
  bathrooms: z.number().int().min(0).default(0),
  areaSquareMeters: z.number().int().positive().optional().nullable(),
  region: z.string().trim().min(1).max(80),
  city: z.string().trim().min(1).max(80),
  subcity: z.string().trim().min(1).max(80),
  woreda: z.string().trim().min(1).max(80),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  isAvailable: z.boolean().default(true),
  amenityIds: z.array(z.string().trim().min(1).max(64)).max(30).default([]),
});

const updatePropertySchema = createPropertySchema.partial().extend({
  status: propertyStatusSchema.optional(),
});

const listQuerySchema = z.object({
  purpose: propertyPurposeSchema.optional(),
  type: propertyTypeSchema.optional(),
  region: z.string().trim().optional(),
  city: z.string().trim().optional(),
  subcity: z.string().trim().optional(),
  minPrice: z.coerce.number().int().positive().optional(),
  maxPrice: z.coerce.number().int().positive().optional(),
  bedrooms: z.coerce.number().int().min(0).optional(),
  bathrooms: z.coerce.number().int().min(0).optional(),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  offset: z.coerce.number().int().min(0).default(0),
});

router.get('/', async (req, res, next) => {
  try {
    const query = parse(listQuerySchema, req.query);

    let request = supabaseAdmin
      .from('properties')
      .select(propertySelect(), { count: 'exact' })
      .eq('status', 'approved')
      .eq('is_available', true)
      .order('created_at', { ascending: false })
      .range(query.offset, query.offset + query.limit - 1);

    request = applyListFilters(request, query);

    const { data, error, count } = await request;
    if (error) throw error;

    res.json({
      data: (data ?? []).map(toPropertyResponse),
      meta: { count, limit: query.limit, offset: query.offset },
    });
  } catch (err) {
    next(err);
  }
});

router.get('/mine', authenticate, async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('properties')
      .select(propertySelect())
      .eq('owner_id', req.user.id)
      .order('created_at', { ascending: false });

    if (error) throw error;
    res.json({ data: (data ?? []).map(toPropertyResponse) });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('properties')
      .select(propertySelect())
      .eq('id', req.params.id)
      .single();

    if (error || !data) throw new NotFoundError('Property not found.');
    if (data.status !== 'approved' || data.is_available !== true) {
      throw new NotFoundError('Property not found.');
    }

    res.json({ data: toPropertyResponse(data) });
  } catch (err) {
    next(err);
  }
});

router.post('/', authenticate, async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    const body = parse(createPropertySchema, req.body);

    const { amenityIds, ...propertyBody } = body;
    await validateAmenityIds(amenityIds);
    const payload = toPropertyInsert(propertyBody, req.user.id);

    const { data, error } = await supabaseAdmin
      .from('properties')
      .insert(payload)
      .select(propertySelect())
      .single();

    if (error) throw error;
    await replaceAmenities(data.id, amenityIds);

    const reloaded = await loadOwnedProperty(data.id, req.user.id);
    await postPublishedListing(reloaded);
    res.status(201).json({ data: toPropertyResponse(reloaded) });
  } catch (err) {
    next(err);
  }
});

router.patch('/:id', authenticate, async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    const body = parse(updatePropertySchema, req.body);
    const existing = await loadOwnedProperty(req.params.id, req.user.id);

    if (body.status && !['draft', 'archived'].includes(body.status)) {
      throw new ValidationError('Owners can only set status to draft or archived.');
    }

    const { amenityIds, ...propertyBody } = body;
    if (amenityIds) await validateAmenityIds(amenityIds);
    const payload = toPropertyUpdate(propertyBody, existing.status);

    let updated = existing;
    if (Object.keys(payload).length > 0) {
      const { data, error } = await supabaseAdmin
        .from('properties')
        .update(payload)
        .eq('id', req.params.id)
        .eq('owner_id', req.user.id)
        .select(propertySelect())
        .single();

      if (error || !data) throw new NotFoundError('Property not found.');
      updated = data;
    }

    if (amenityIds) {
      await replaceAmenities(req.params.id, amenityIds);
      updated = await loadOwnedProperty(req.params.id, req.user.id);
    }

    res.json({ data: toPropertyResponse(updated) });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/submit', authenticate, async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    await loadOwnedProperty(req.params.id, req.user.id);

    const { data, error } = await supabaseAdmin
      .from('properties')
      .update({
        status: 'approved',
        submitted_at: new Date().toISOString(),
        approved_at: new Date().toISOString(),
        approved_by: req.user.id,
      })
      .eq('id', req.params.id)
      .eq('owner_id', req.user.id)
      .select(propertySelect())
      .single();

    if (error || !data) throw new NotFoundError('Property not found.');
    await postPublishedListing(data);
    res.json({ data: toPropertyResponse(data) });
  } catch (err) {
    next(err);
  }
});

router.delete('/:id', authenticate, async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    await loadOwnedProperty(req.params.id, req.user.id);

    const { error } = await supabaseAdmin
      .from('properties')
      .delete()
      .eq('id', req.params.id)
      .eq('owner_id', req.user.id);

    if (error) throw error;
    res.status(204).send();
  } catch (err) {
    next(err);
  }
});

function parse(schema, value) {
  const result = schema.safeParse(value);
  if (!result.success) {
    throw new ValidationError(validationMessage(result.error));
  }
  return result.data;
}

function requireOwnerOrAdmin(user) {
  if (!['owner', 'admin'].includes(user.role)) {
    throw new ForbiddenError('Only owners can manage property listings.');
  }
}

function propertySelect() {
  return `
    *,
    property_amenities (
      amenity_id,
      amenities (
        id,
        label_en,
        label_am
      )
    )
  `;
}

function applyListFilters(request, query) {
  let filtered = request;

  if (query.purpose) filtered = filtered.eq('purpose', query.purpose);
  if (query.type) filtered = filtered.eq('type', query.type);
  if (query.region) filtered = filtered.ilike('region', query.region);
  if (query.city) filtered = filtered.ilike('city', query.city);
  if (query.subcity) filtered = filtered.ilike('subcity', query.subcity);
  if (query.minPrice) filtered = filtered.gte('price_etb', query.minPrice);
  if (query.maxPrice) filtered = filtered.lte('price_etb', query.maxPrice);
  if (query.bedrooms !== undefined) filtered = filtered.gte('bedrooms', query.bedrooms);
  if (query.bathrooms !== undefined) filtered = filtered.gte('bathrooms', query.bathrooms);

  return filtered;
}

function toPropertyInsert(body, ownerId) {
  return {
    owner_id: ownerId,
    status: 'approved',
    submitted_at: new Date().toISOString(),
    approved_at: new Date().toISOString(),
    approved_by: ownerId,
    purpose: body.purpose,
    type: body.type,
    title: body.title,
    description: body.description ?? null,
    price_etb: body.priceEtb,
    bedrooms: body.bedrooms,
    bathrooms: body.bathrooms,
    area_square_meters: body.areaSquareMeters ?? null,
    region: body.region,
    city: body.city,
    subcity: body.subcity,
    woreda: body.woreda,
    latitude: body.latitude ?? null,
    longitude: body.longitude ?? null,
    is_available: body.isAvailable,
  };
}

function toPropertyUpdate(body, currentStatus) {
  const update = {};
  const fieldMap = {
    purpose: 'purpose',
    type: 'type',
    title: 'title',
    description: 'description',
    priceEtb: 'price_etb',
    bedrooms: 'bedrooms',
    bathrooms: 'bathrooms',
    areaSquareMeters: 'area_square_meters',
    region: 'region',
    city: 'city',
    subcity: 'subcity',
    woreda: 'woreda',
    latitude: 'latitude',
    longitude: 'longitude',
    isAvailable: 'is_available',
    status: 'status',
  };

  for (const [inputKey, dbKey] of Object.entries(fieldMap)) {
    if (body[inputKey] !== undefined) update[dbKey] = body[inputKey];
  }

  if (currentStatus === 'rejected' && update.status === undefined) {
    update.status = 'draft';
  }

  return update;
}

async function replaceAmenities(propertyId, amenityIds) {
  const uniqueAmenityIds = [...new Set(amenityIds)];

  const { error: deleteError } = await supabaseAdmin
    .from('property_amenities')
    .delete()
    .eq('property_id', propertyId);

  if (deleteError) throw deleteError;

  if (uniqueAmenityIds.length === 0) return;

  const { error: insertError } = await supabaseAdmin.from('property_amenities').insert(
    uniqueAmenityIds.map((amenityId) => ({
      property_id: propertyId,
      amenity_id: amenityId,
    }))
  );

  if (insertError) throw insertError;
}

async function validateAmenityIds(amenityIds) {
  const uniqueAmenityIds = [...new Set(amenityIds)];
  if (uniqueAmenityIds.length === 0) return;

  const { data, error } = await supabaseAdmin
    .from('amenities')
    .select('id')
    .in('id', uniqueAmenityIds);

  if (error) throw error;

  const foundIds = new Set((data ?? []).map((amenity) => amenity.id));
  const missingIds = uniqueAmenityIds.filter((amenityId) => !foundIds.has(amenityId));
  if (missingIds.length > 0) {
    throw new ValidationError('One of the chosen amenities is not available. Please refresh and try again.');
  }
}

async function loadOwnedProperty(propertyId, ownerId) {
  const { data, error } = await supabaseAdmin
    .from('properties')
    .select(propertySelect())
    .eq('id', propertyId)
    .eq('owner_id', ownerId)
    .single();

  if (error || !data) throw new NotFoundError('Property not found.');
  return data;
}

function toPropertyResponse(row) {
  return {
    id: row.id,
    ownerId: row.owner_id,
    purpose: row.purpose,
    type: row.type,
    status: row.status,
    title: row.title,
    description: row.description,
    priceEtb: row.price_etb,
    bedrooms: row.bedrooms,
    bathrooms: row.bathrooms,
    areaSquareMeters: row.area_square_meters,
    location: {
      country: row.country,
      region: row.region,
      city: row.city,
      subcity: row.subcity,
      woreda: row.woreda,
      latitude: row.latitude,
      longitude: row.longitude,
    },
    isAvailable: row.is_available,
    submittedAt: row.submitted_at,
    approvedAt: row.approved_at,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    amenities: (row.property_amenities ?? []).map((item) => ({
      id: item.amenities?.id ?? item.amenity_id,
      labelEn: item.amenities?.label_en,
      labelAm: item.amenities?.label_am,
    })),
  };
}

async function postPublishedListing(property) {
  if (!telegramConfigured()) return;
  const { data: prior, error: readError } = await supabaseAdmin
    .from('yenebet_telegram_listing_posts')
    .select('status')
    .eq('property_id', property.id)
    .maybeSingle();
  if (readError) {
    console.error('Telegram listing post state could not be read', { propertyId: property.id, code: readError.code });
    return;
  }
  if (prior?.status === 'sent') return;

  const { error: writeError } = await supabaseAdmin
    .from('yenebet_telegram_listing_posts')
    .upsert({ property_id: property.id, status: 'pending', last_error: null }, { onConflict: 'property_id' });
  if (writeError) {
    console.error('Telegram listing post could not be queued', { propertyId: property.id, code: writeError.code });
    return;
  }

  const location = [property.subcity, property.city, property.region].filter(Boolean).join(', ');
  const purpose = property.purpose === 'sale' ? 'For sale' : 'For rent';
  const listingUrl = `${(env.YENEBET_WEB_ORIGIN || 'https://yenebet.vercel.app').replace(/\/$/, '')}/#listing/${encodeURIComponent(property.id)}`;
  const lines = [
    `<b>${escapeTelegramHtml(property.title)}</b>`,
    `${purpose} · ETB ${Number(property.price_etb).toLocaleString('en-US')}${property.purpose === 'rent' ? ' / month' : ''}`,
    `${Number(property.bedrooms) || 0} bed · ${Number(property.bathrooms) || 0} bath`,
    escapeTelegramHtml(location),
    `<a href="${escapeTelegramHtml(listingUrl)}">View listing</a>`,
  ];
  try {
    const sent = await telegramSendMessage(env.TELEGRAM_GROUP_CHAT_ID, lines.join('\n'), { parse_mode: 'HTML', disable_web_page_preview: false });
    const { error } = await supabaseAdmin.from('yenebet_telegram_listing_posts').update({
      status: 'sent',
      telegram_message_id: sent.message_id,
      sent_at: new Date().toISOString(),
      last_error: null,
    }).eq('property_id', property.id);
    if (error) console.error('Telegram listing post receipt could not be saved', { propertyId: property.id, code: error.code });
  } catch (error) {
    await supabaseAdmin.from('yenebet_telegram_listing_posts').update({ status: 'failed', last_error: `Telegram HTTP ${error.status || 'error'}` }).eq('property_id', property.id);
    console.error('Telegram listing post failed', { propertyId: property.id, status: error.status || null });
  }
}

export { router as propertiesRouter };
