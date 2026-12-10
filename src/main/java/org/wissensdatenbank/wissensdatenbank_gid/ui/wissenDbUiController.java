package org.wissensdatenbank.wissensdatenbank_gid.ui;


import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class wissenDbUiController {

    @GetMapping("/overview")
    public String overview(){
        return "overview";
    }
}
