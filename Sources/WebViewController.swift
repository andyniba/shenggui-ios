import UIKit
import WebKit
import AVFoundation

/// 声轨播放器的 iPhone 外壳：一个全屏 WKWebView，指向电脑上跑着的 musicdl 服务。
final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    private let addressKey = "sg.server"
    private var webView: WKWebView!
    private let spinner = UIActivityIndicatorView(style: .large)
    private let hint = UILabel()
    private var started = false

    private var savedAddress: String {
        let v = UserDefaults.standard.string(forKey: addressKey) ?? ""
        return v.isEmpty ? "172.20.10.10:5000" : v
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.074, green: 0.066, blue: 0.102, alpha: 1)

        let conf = WKWebViewConfiguration()
        conf.allowsInlineMediaPlayback = true
        conf.mediaTypesRequiringUserActionForPlayback = []
        conf.allowsAirPlayForMediaPlayback = true

        webView = WKWebView(frame: .zero, configuration: conf)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        spinner.color = .white
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        hint.text = "连不上电脑上的音乐服务\n请确认电脑开着、start.bat 在跑，且手机和电脑在同一个 Wi-Fi\n长按屏幕 1.5 秒可以修改电脑地址"
        hint.numberOfLines = 0
        hint.textAlignment = .center
        hint.font = .systemFont(ofSize: 13)
        hint.textColor = UIColor(white: 1, alpha: 0.45)
        hint.translatesAutoresizingMaskIntoConstraints = false
        hint.isHidden = true
        view.addSubview(hint)
        NSLayoutConstraint.activate([
            hint.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hint.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 16),
            hint.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, multiplier: 0.82)
        ])

        let press = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        press.minimumPressDuration = 1.5
        press.cancelsTouchesInView = false
        view.addGestureRecognizer(press)

        prepareAudioSession()
        NotificationCenter.default.addObserver(self, selector: #selector(appDidEnterBackground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !started else { return }
        started = true
        if UserDefaults.standard.string(forKey: addressKey) == nil {
            askAddress(firstRun: true)
        } else {
            loadPage()
        }
    }

    private func prepareAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            print("audio session error: \(error)")
        }
    }

    @objc private func appDidEnterBackground() {
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func makeURL(_ raw: String) -> URL? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        let lower = s.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            s = "http://" + s
        }
        return URL(string: s)
    }

    private func loadPage() {
        guard let url = makeURL(savedAddress) else {
            askAddress(firstRun: false)
            return
        }
        spinner.startAnimating()
        hint.isHidden = true
        webView.load(URLRequest(url: url))
    }

    @objc private func handleLongPress(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        let sheet = UIAlertController(title: "播放器设置", message: "当前地址：\(savedAddress)", preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "修改电脑地址", style: .default) { [weak self] _ in
            self?.askAddress(firstRun: false)
        })
        sheet.addAction(UIAlertAction(title: "刷新页面", style: .default) { [weak self] _ in
            self?.webView.reload()
        })
        sheet.addAction(UIAlertAction(title: "回到首页", style: .default) { [weak self] _ in
            self?.loadPage()
        })
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        }
        present(sheet, animated: true)
    }

    private func askAddress(firstRun: Bool) {
        let alert = UIAlertController(title: firstRun ? "连接电脑上的音乐服务" : "修改电脑地址",
                                      message: "填电脑的局域网 IP 和端口，例如 172.20.10.10:5000",
                                      preferredStyle: .alert)
        alert.addTextField { tf in
            tf.placeholder = "172.20.10.10:5000"
            tf.text = self.savedAddress
            tf.keyboardType = .URL
            tf.autocapitalizationType = .none
            tf.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title: "打开", style: .default) { [weak self, weak alert] _ in
            guard let self = self else { return }
            let text = alert?.textFields?.first?.text ?? ""
            UserDefaults.standard.set(text.trimmingCharacters(in: .whitespacesAndNewlines), forKey: self.addressKey)
            self.loadPage()
        })
        if !firstRun {
            alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        }
        present(alert, animated: true)
    }

    private func showFailure() {
        spinner.stopAnimating()
        hint.isHidden = false
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        spinner.stopAnimating()
        hint.isHidden = true
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showFailure()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showFailure()
    }

    // MARK: - WKUIDelegate

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }
}
