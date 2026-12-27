# APIs used in the app

Hosts can be overridden at build time.

| Host | Dart define | Default |
|---|---|---|
| Gateway | `API_BASE_URL` | `https://a2c-develop-gateway.oanstaging.com` |
| Catalog | `CATALOG_API_BASE_URL` | `https://a2c.development.oanstaging.com` |
| Consent | `CONSENT_API_BASE_URL` | `https://a2c-development.oanstaging.com` |
| Grievance | `GRIEVANCE_API_BASE_URL` | `https://grievance.development.oanstaging.com` |

Calls go through `ApiClient` unless noted. JSON requests send `accept: application/json` and `content-type: application/json`.

Signed-in calls send `Authorization: Bearer` when a token is stored. Consent and grievance hosts also send the portal `Cookie` (`auth_token`, `refresh_token`, `session_remember`, `session_activity`) when a website session was saved. The gateway catalog call does not send that portal cookie.

## Auth

### Register

`POST {gateway}/v1/auth/register`

No auth.

```json
{
  "email": "",
  "password": "",
  "full_name": "",
  "phone_number": "",
  "role": "farmer"
}
```

### Login

`POST {gateway}/v1/auth/login`

No auth.

```json
{ "usr": "", "pwd": "" }
```

### Portal login

`POST {consent}/api/auth/login`

No auth. The response `Set-Cookie` supplies `auth_token`.

```json
{ "usr": "", "pwd": "", "rememberMe": true }
```

### National ID (eSignet)

Signed-out farmers land on the hosted eSignet page. The farmer service starts National ID sign-in, then `POST /v1/auth/iam/token` and `GET /v1/auth/me`. The Fayda ID is read from those payloads, the access token, and later profile calls when a field such as `fayda_id`, `individual_id`, or `national_id` is present. Credit autofills that ID on the consent form.

### Refresh session

`POST {consent}/api/auth/refresh`

Used before consent, profile, password, and grievance calls. No body.

## Profile

### Profile

`GET {catalog}/api/proxy/v1/me/profile`

Reads `data.personal_information` (`full_name`, `email_address`, `phone_number`, `gender`, `language`, `user_image`) and `data.account_information` (`user_role`, `organization`, `employee_id`, `member_since`). Null personal fields stay empty on the profile screens.

### Dashboard

`GET {consent}/api/proxy/v1/me/dashboard`

Mapped fields include `farmer_id`, `farmland_size_hectares`, `source_of_income`, `first_name`, `last_name`, `kebele`, `woreda`, and `region`.

### Change password

`PATCH {consent}/api/proxy/v1/me/password`

```json
{ "current_password": "", "new_password": "" }
```

Confirm password is checked only on the phone.

## Credit and consent

### Loan catalog

Tried in this order:

1. `GET {catalog}/api/proxy/v1/catalog/products?sort_by=product_name&limit=10&start=0` and the following pages while `pagination.has_next` is true. `{catalog}` is `CATALOG_API_BASE_URL`, default `https://a2c.development.oanstaging.com`.
2. If that call is not OK: `GET {gateway}/v1/catalog/products?limit=20&start=0`

The gateway call uses the bearer token only.

Tapping a loan offer calls `GET {catalog}/api/proxy/v1/banks/me/products/{productId}`, then consent reasons and allowed fields, before the loan page opens. The product is `data.product`. Amount, interest, tenure, bank, and category come from that product. `attributes.crop-registry` and `attributes.land-registry` show the matching registry buttons. Those buttons stay on screen and do not open another page. If that call fails, the offer already on screen stays.

### List consents

`GET {farmer}/consent/v1/consents?page=1&size=5`

The farmer service (`CONSENT_SERVICE_BASE_URL`, default `https://farmer-app-service.development.oanstaging.com`). Version is `CONSENT_API_VERSION`, default `v1`. The app follows `pagination.has_next`, up to 20 pages. Rows are `data`. An empty list leaves the consents already on screen. A failed or offline call does the same.

### Consent reasons

`GET {catalog}/api/proxy/v1/consent/reasons`

Called when a loan offer is tapped, before the loan page opens. The first reason is selected on the consent form.

### Allowed fields

`GET {catalog}/api/proxy/v1/consent/allowed-fields`

Called when a loan offer is tapped, before the loan page opens. Every returned field starts selected. Names such as `CROPSOWN_REGISTRY.cluster_details` are grouped by registry.

### Request consent

`POST {catalog}/api/proxy/v1/consent/requests`

```json
{
  "fayda_id": "",
  "consent_type": "specific",
  "consent_reason_id": 1,
  "validity_months": 1,
  "allowed_data_field_ids": [1, 2]
}
```

Submit & Request OTP sends this call. `consent_type` is `specific` or `baseline`. Duration ids `month1`, `month2`, `month6`, and `year1` map to 1, 2, 6, and 12 months. Success requires `data.consent_request`. The response also carries `masked_phone`, `otp_expires_at`, and `transaction_id`.

### Verify consent OTP

`POST {catalog}/api/proxy/v1/consent/requests/{consentRequest}/verify-otp`

```json
{ "otp_code": "" }
```

Success is HTTP OK and `data.status` containing `approv` or `verified`. The next GET uses `data.consent_request` from this response.

### Resend consent OTP

`POST {catalog}/api/proxy/v1/consent/requests/{consentRequest}/resend-otp`

Body is `{}`. Success requires `data.consent_request`. The loan OTP screen waits 60 seconds before this call can be sent again.

### Consent request

`GET {catalog}/api/proxy/v1/consent/requests/{consentRequest}`

The id comes from the verify OTP response `data.consent_request`. Used for purpose, validity, and `data_scopes`.

### Fetch farmer data

`POST {catalog}/api/proxy/v1/consent/requests/{consentRequest}/farmer-data`

Body is `{}`.

Then:

`GET {catalog}/api/proxy/v1/loan-applications/basic-profile?include_consent_data=1`

Success requires `data.consent_request.data_fetched` true, or `farmer_data` / `registry_view`.

### Loan metadata

`GET {catalog}/api/proxy/v1/loan-applications/metadata`

### Create application

`POST {catalog}/api/proxy/v1/applications`

```json
{
  "loan_product": "",
  "requested_amount": 0,
  "loan_reason": "seeds",
  "consent_request": ""
}
```

The id is read from `data.application_id`. Save as Draft posts this body and leaves the application unsubmitted. Submit application posts the same body, then submits the new id.

### Submit application

`POST {catalog}/api/proxy/v1/applications/{applicationId}/submit`

Body is `{}`.

### List applications

`GET {catalog}/api/proxy/v1/applications?page=1&page_size=100`

A row with `status` `Active`, and with `submitted_at`, `stage_id`, and `stage_label` empty, is a draft. The history list shows that row as Draft.

### Application detail

`GET {catalog}/api/proxy/v1/applications/{applicationId}`

## Grievances

Grievance calls use the grievance host. Session refresh still uses the consent host.

### Administrative areas

`GET {grievance}/api/proxy/api/v1/administrative-areas?level_name={level}&limit=200`

`parent` is added for a child level.

| Step | `level_name` | `parent` |
|---|---|---|
| Region | `Region` | none |
| Zone | `Zone` | region id |
| Woreda | `Woreda` | zone id |
| Kebele | `Kebele` | woreda id |

Rows come from `data.areas` (`area_id`, `area_name`). The region list is loaded when the farmer reaches grievance details. Choosing a region, zone, or woreda loads the next level.

### Grievance options

`GET {grievance}/api/proxy/api/v1/grievances/options`

Called before the submit grievance form opens. Service categories come from `data.service_categories` (`code`, `category_name`). Grievance types come from `data.grievance_types` (`grievance_type_id`, `type_name`, `service_category`). The type list is filtered by the selected category name. `data.submission_channels` includes `Mobile App`, which is the default channel posted as `submission_channel`.

### Service providers

`GET {grievance}/api/proxy/api/v1/service-providers?page_size=20`

Called when the farmer taps Service Provider on grievance details. Rows come from `data.items`. The list shows `name`, with `type` and `area.name` under it. The app follows `pagination.has_next`. Submit posts the selected `id`.

### Submit grievance

`POST {grievance}/api/proxy/api/v1/grievances`

The body is multipart form data:

| Field | Value |
|---|---|
| `client_submission_uuid` | UUID generated on the device |
| `submission_channel` | Channel label, such as `Web Portal` |
| `submitter_type` | Submitter label, such as `Cooperative` |
| `submitter_name` | Farmer, representative, or official name |
| `country_code` | `+251` |
| `phone_number` | National number |
| `contact_email` | Contact email |
| `administrative_area` | Most specific selected area id |
| `administrative_unit` | Selected kebele name |
| `service_category` | Category name, such as `Schemes` |
| `grievance_type` | Type id, such as `GTYPE-00972` |
| `associated_service_provider` | Provider id, such as `SP-00720` |
| `description` | Written details, or the voice-note fallback |
| `desired_outcome` | Requested outcome |
| `consent_given` | `1` or `0` |
| `is_anonymous` | `1` or `0` |
| `file` | Evidence and voice note, repeated |

Empty optional fields are omitted. Success uses `data.ticket_number`.

### List grievances

`GET {grievance}/api/proxy/api/v1/grievances?page={page}&page_size=10`

The app follows `pagination.has_next`, up to 20 pages. Rows are `data.items`.

### Track grievance

`GET {grievance}/api/proxy/api/v1/grievances?page=1&page_size=10&search={reference}`

An exact ticket match is preferred. Otherwise the first item is used.

## Market prices

Commodity calls use the farmer service (`MARKETPLACE_API_BASE_URL`, default `https://farmer-app-service.development.oanstaging.com`). The version segment is `MARKETPLACE_API_VERSION`, default `v1`. Signed-in calls send the farmer bearer token and the eSignet `auth_token` cookie.

### List commodities

`GET {marketplace}/marketplace/v1/market-prices/commodities?page=1&limit=100`

### Crops

`GET {marketplace}/marketplace/v1/market-prices/commodities?type=crop&limit=100`

### Livestock

`GET {marketplace}/marketplace/v1/market-prices/commodities?type=livestock&limit=100`

Rows are `data` (`id`, `name`, `commodity_type`, `subcategory`, `unit`). The price board keeps its current cards and adds commodities that are not already listed. Crops load with the crops tab. Livestock loads when that tab is opened. A failed or offline call leaves that board unchanged.

### Search commodities

`GET {marketplace}/marketplace/v1/market-prices/commodities?search={name}&limit=20`

Same row shape. An empty search shows the board again. A failed search leaves the list already on screen.

### List markets

`GET {marketplace}/marketplace/v1/market-prices/markets?page=1&limit=100`

### Markets in a region

`GET {marketplace}/marketplace/v1/market-prices/markets?region={region}&limit=20`

The region chips send `Oromia`, `Amhara`, or `Sidama`. Later pages add `page` while `pagination.hasNext` is true.

### Search markets

`GET {marketplace}/marketplace/v1/market-prices/markets?search={name}&limit=20`

### Nearby markets by coordinates

`GET {marketplace}/marketplace/v1/market-prices/markets/nearby?lat={lat}&lon={lon}&radius_km=150&limit=5`

Used for Nearest when the farmer profile has no region, zone, and woreda. Coordinates come from the saved weather city, or Addis Ababa.

### Nearby markets by place

`GET {marketplace}/marketplace/v1/market-prices/markets/nearby?region={region}&zone={zone}&woreda={woreda}`

Used for Nearest when the profile has all three names.

### List markets (alias)

`GET {marketplace}/marketplace/v1/market-prices/marketplaces?limit=20`

Same rows as the markets list. The All chip loads this alias after the paged markets call and keeps the first copy of each id. Later pages add `page` while `pagination.hasNext` is true.

Market rows are `data` (`id`, `name`, `region`, `zone`, `woreda`, `location_level`, `lat`, `lon`, and `distance_km` for nearby). A failed or offline call leaves the markets already on screen.

## Notifications

All three use the gateway.

### List

`GET {gateway}/v1/notifications?read_status=all&limit=20&start=0`

Rows are `data.notifications`.

### Mark read

`PATCH {gateway}/v1/notifications/read`

```json
{ "notification_ids": [""] }
```

### Delete all

`DELETE {gateway}/v1/notifications`

## FAQ chat

`POST {gateway}/api/chat`

```json
{ "message": "", "language": "en" }
```

The answer is read from `answer`, `response`, `reply`, `content`, `text`, or `message`. Offline, the last saved answer is shown.

## Weather

`GET https://api.open-meteo.com/v1/forecast`

Not an OAN API. No auth. Results are cached on the phone for 60 minutes.

Query:

| Name | Value |
|---|---|
| `latitude` | city latitude |
| `longitude` | city longitude |
| `current` | `temperature_2m,relative_humidity_2m,weather_code` |
| `hourly` | `temperature_2m,weather_code` |
| `daily` | `weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max` |
| `timezone` | `Africa/Addis_Ababa` |
| `forecast_days` | `7` |

## Library

`POST https://www.youtube.com/youtubei/v1/browse?prettyPrint=false&key={webClientKey}`

Public videos for the Ministry of Agriculture Ethiopia channel. The web client key is in `lib/features/library/data/youtube_catalog.dart`. Playback uses `https://www.youtube-nocookie.com/embed/{videoId}`. Thumbnails use `https://i.ytimg.com/vi/{videoId}/hqdefault.jpg`.

## Offline sync

`POST {SYNC_ENDPOINT}`

Set with `--dart-define=SYNC_ENDPOINT=...`. When the define is empty, the call is skipped.

```json
{
  "operations": [
    {
      "entityType": "",
      "entityId": "",
      "action": "",
      "payload": {},
      "revision": 0
    }
  ]
}
```

This call does not send the farmer bearer token.
