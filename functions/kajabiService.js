const axios = require("axios");
const KAJABI_BASE_URL = "https://api.kajabi.com";
async function getKajabiAccessToken() {
  const clientId = process.env.KAJABI_CLIENT_ID;
  const clientSecret = process.env.KAJABI_CLIENT_SECRET;
  if (!clientId || !clientSecret) {
    throw new Error("Kajabi API credentials are missing.");
  }
  const body = new URLSearchParams({
    grant_type: "client_credentials",
    client_id: clientId,
    client_secret: clientSecret,
  });
  const response = await axios.post(
    `${KAJABI_BASE_URL}/v1/oauth/token`,
    body.toString(),
    {
      headers: {
        "Content-Type": "application/x-www-form-urlencoded",
        Accept: "application/json",
      },
    }
  );
  return response.data.access_token;
}
async function kajabiGet(endpoint, params = {}) {
  const accessToken = await getKajabiAccessToken();
  const response = await axios.get(
    `${KAJABI_BASE_URL}/v1/${endpoint}`,
    {
      headers: {
        Authorization: `Bearer ${accessToken}`,
        Accept: "application/vnd.api+json",
      },
      params,
    }
  );
  return response.data;
}
module.exports = {
  getKajabiAccessToken,
  kajabiGet,
};