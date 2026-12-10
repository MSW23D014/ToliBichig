using System.Net.Http;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace ToliBichig;

public sealed class WordEntry
{
    [JsonPropertyName("english")] public string English { get; set; } = "";
    [JsonPropertyName("mongolian")] public string Mongolian { get; set; } = "";
    [JsonPropertyName("russian")] public string Russian { get; set; } = "";
}
public sealed class DictionaryData
{
    [JsonPropertyName("words")] public Dictionary<string, WordEntry>? Words { get; set; }
    [JsonPropertyName("favorites")] public Dictionary<string, bool>? Favorites { get; set; }
}
internal sealed class FirebaseService
{
    // Firebase Console-оос хуулж, дараах хоёр утгыг солино.
    public const string DatabaseUrl = "https://tolibichig-a6904-default-rtdb.firebaseio.com/";
    public const string ApiKey = "AIzaSyCQ3hpF28XMMqROe8Y1pCAvfJlQ1WDc2Ug";
    private static readonly HttpClient Http = new() { Timeout = TimeSpan.FromSeconds(30) };
    private string uid = "", token = "", refreshToken = "";
    private DateTimeOffset expires;

    private static StringContent JsonContent(object value) =>
        new(JsonSerializer.Serialize(value), Encoding.UTF8, "application/json");
    private static async Task<string> ResponseText(HttpResponseMessage response)
    {
        using (response)
        {
            string body = await response.Content.ReadAsStringAsync();
            if (!response.IsSuccessStatusCode)
            {
                string message = $"Firebase: HTTP {(int)response.StatusCode}";
                try
                {
                    using var doc = JsonDocument.Parse(body);
                    if (doc.RootElement.TryGetProperty("error", out var error))
                    {
                        if (error.ValueKind == JsonValueKind.String) message += " — " + error.GetString();
                        else if (error.ValueKind == JsonValueKind.Object && error.TryGetProperty("message", out var detail)) message += " — " + detail.GetString();
                    }
                }
                catch (JsonException) { }
                throw new InvalidOperationException(message);
            }
            return body;
        }
    }
    public async Task SignInAsync(string email, string password)
    {
        if (ApiKey == "YOUR_WEB_API_KEY" || DatabaseUrl.Contains("YOUR-PROJECT"))
            throw new InvalidOperationException("FirebaseService.cs дотор DatabaseUrl болон ApiKey-аа солино уу.");
        using var content = JsonContent(new { email, password, returnSecureToken = true });
        string body = await ResponseText(await Http.PostAsync(
            "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + Uri.EscapeDataString(ApiKey), content));
        using var doc = JsonDocument.Parse(body);
        var root = doc.RootElement;
        uid = root.GetProperty("localId").GetString()!;
        token = root.GetProperty("idToken").GetString()!;
        refreshToken = root.GetProperty("refreshToken").GetString()!;
        expires = DateTimeOffset.UtcNow.AddSeconds(int.Parse(root.GetProperty("expiresIn").GetString()!));
    }
    private async Task RefreshIfNeeded()
    {
        if (string.IsNullOrEmpty(uid)) throw new InvalidOperationException("Firebase-д эхлээд нэвтэрнэ үү.");
        if (DateTimeOffset.UtcNow < expires.AddMinutes(-2)) return;
        using var content = new FormUrlEncodedContent(new Dictionary<string,string>
        {
            ["grant_type"] = "refresh_token", ["refresh_token"] = refreshToken
        });
        string body = await ResponseText(await Http.PostAsync(
            "https://securetoken.googleapis.com/v1/token?key=" + Uri.EscapeDataString(ApiKey), content));
        using var doc = JsonDocument.Parse(body);
        var root = doc.RootElement;
        token = root.GetProperty("id_token").GetString()!;
        refreshToken = root.GetProperty("refresh_token").GetString()!;
        expires = DateTimeOffset.UtcNow.AddSeconds(int.Parse(root.GetProperty("expires_in").GetString()!));
    }
    private async Task<string> SendAsync(HttpMethod method, string path, object? value = null)
    {
        await RefreshIfNeeded();
        string url = DatabaseUrl.TrimEnd('/') + "/users/" + Uri.EscapeDataString(uid)
            + (path.Length == 0 ? "" : "/" + path) + ".json?auth=" + Uri.EscapeDataString(token);
        using var request = new HttpRequestMessage(method, url);
        if (value != null) request.Content = JsonContent(value);
        return await ResponseText(await Http.SendAsync(request));
    }
    public async Task<DictionaryData> LoadAsync() =>
        JsonSerializer.Deserialize<DictionaryData>(await SendAsync(HttpMethod.Get, "")) ?? new();
    public async Task SaveWordAsync(string id, WordEntry word) =>
        _ = await SendAsync(HttpMethod.Put, "words/" + id, word);
    public async Task DeleteWordAsync(string id) =>
        _ = await SendAsync(HttpMethod.Patch, "", new Dictionary<string, object?>
        { ["words/" + id] = null, ["favorites/" + id] = null });
    public async Task SetFavoriteAsync(string id, bool favorite)
    {
        if (favorite) await SendAsync(HttpMethod.Put, "favorites/" + id, true);
        else await SendAsync(HttpMethod.Delete, "favorites/" + id);
    }
}
