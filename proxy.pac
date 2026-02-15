function FindProxyForURL(url, host) {
    // BBC domains -> UK proxy via gateway
    if (shExpMatch(host, "*.bbc.co.uk") ||
        shExpMatch(host, "*.bbc.com") ||
        shExpMatch(host, "*.bbci.co.uk")) {
        return "PROXY 10.13.13.1:8888";
    }
    
    // France TV domains -> FR proxy via gateway
    if (shExpMatch(host, "*.france.tv") ||
        shExpMatch(host, "*.francetv.fr") ||
        shExpMatch(host, "*.tf1.fr")) {
        return "PROXY 10.13.13.1:8888";
    }
    
    // Everything else goes direct
    return "DIRECT";
}

