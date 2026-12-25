// Starting point of the web application (created by the Visual Studio "Blazor Web App" template, not changed by us).
// It starts the web server and shows the pages of the Components/Pages folder.
// Our code is in Components/Pages (one .razor file for each page), Components/DbValues.cs and wwwroot/charts.js.
// The Entity Framework model (EDMX) is in the EcoLoopData project.

using EcoLoopWeb.Components;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error", createScopeForErrors: true);
    // The default HSTS value is 30 days. You may want to change this for production scenarios, see https://aka.ms/aspnetcore-hsts.
    app.UseHsts();
}
app.UseStatusCodePagesWithReExecute("/not-found", createScopeForStatusCodePages: true);
app.UseHttpsRedirection();

app.UseAntiforgery();

app.MapStaticAssets();
app.MapRazorComponents<App>()
    .AddInteractiveServerRenderMode();

app.Run();
