// EcoLoop - charts of the home page
//
// Chart.js (lib/chartjs/chart.umd.js) is an open-source JavaScript library that draws charts.
// We did not write that file, we only call it from the drawChart function below.
// Home.razor calls drawChart once for every chart:
//     JS.InvokeVoidAsync("drawChart", canvasId, type, title, labels, values, horizontal)
//
// canvasId   : id of the <canvas> element in Home.razor (the chart is drawn on it)
// type       : kind of chart: "bar", "line" or "doughnut"
// title      : name of the numbers (shown when the mouse is on the chart)
// labels     : list of texts (months, statuses, business names ...)
// values     : list of numbers, in the same order as the labels
// horizontal : true = the bars go from left to right

window.drawChart = function (canvasId, type, title, labels, values, horizontal) {

    // find the <canvas> element; if the page does not have it, do nothing
    var canvas = document.getElementById(canvasId);
    if (canvas == null) {
        return;
    }

    // if a chart is already drawn on this canvas (Refresh Data button), remove it first
    var oldChart = Chart.getChart(canvas);
    if (oldChart != null) {
        oldChart.destroy();
    }

    // colors of the EcoLoop theme
    var colors = ["#1f6845", "#7dbb98", "#e0a526", "#c0504d", "#8a9a91"];

    // the numbers of the chart; bars and points are dark green
    var dataset = { label: title, data: values, backgroundColor: colors[0] };

    // a doughnut gets a different color for every slice
    if (type == "doughnut") {
        dataset.backgroundColor = colors;
    }

    // a line chart also needs the color of the line
    if (type == "line") {
        dataset.borderColor = colors[0];
    }

    // settings of the chart
    var options = {
        // the chart fills the box that Home.razor gives it (class eco-chart-box)
        maintainAspectRatio: false,
        // the list of colors (legend) is shown only under the doughnut
        plugins: { legend: { display: type == "doughnut", position: "bottom" } }
    };

    // bar and line charts: the number axis starts from 0
    if (type != "doughnut") {
        options.scales = { x: { beginAtZero: true }, y: { beginAtZero: true } };
    }

    // horizontal bars: the texts are on the left (y axis)
    if (horizontal) {
        options.indexAxis = "y";
    }

    // draw the chart on the canvas
    new Chart(canvas, {
        type: type,
        data: { labels: labels, datasets: [dataset] },
        options: options
    });
};
